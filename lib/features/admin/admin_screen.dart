import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/verification_provider.dart';
import '../../core/repositories/verification_repository.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';
import 'admin_payouts_tab.dart';

/// لوحة إدارة بسيطة: مراجعة الحالات المشبوهة فقط (القرار النهائي بشري)
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remote = ref.read(verificationRepositoryProvider).isRemote;
    final appBar = AppBar(
      leading: const AppBackButton(fallback: '/profile'),
      title: Text(context.tr('tAdminTitle')),
      actions: const [LanguageButton(), ThemeButton()],
      bottom: remote
          ? TabBar(
              tabs: [
                Tab(text: context.tr('tTabVerification')),
                Tab(text: context.tr('tTabPayouts')),
              ],
            )
          : null,
    );

    if (!remote) return Scaffold(appBar: appBar, body: const _DemoAdmin());

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: appBar,
        body: const TabBarView(
          children: [_RemoteAdmin(), AdminPayoutsTab()],
        ),
      ),
    );
  }
}

/// الوضع التجريبي: حالات وهمية كما كانت
class _DemoAdmin extends ConsumerWidget {
  const _DemoAdmin();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cases =
        ref.watch(adminCasesProvider).where((c) => c.decision == 'pending');
    final verif = ref.watch(verificationProvider);
    final hasOwn = verif.status == VerifStatus.flagged;
    final empty = cases.isEmpty && !hasOwn;

    void done() => ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('tDecided'))));

    return empty
        ? EmptyState(
            icon: Icons.fact_check_outlined,
            text: context.tr('tAdminEmpty'),
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                context.tr('tAdminIntro'),
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: context.subText,
                ),
              ),
              const SizedBox(height: 14),
              if (hasOwn)
                FadeIn(
                  child: _CaseCard(
                    name: mockUserName,
                    reason: context.tr('tReasonBlurry'),
                    onApprove: () {
                      ref
                          .read(verificationProvider.notifier)
                          .setStatus(VerifStatus.approved);
                      done();
                    },
                    onReject: () {
                      ref
                          .read(verificationProvider.notifier)
                          .setStatus(VerifStatus.rejected);
                      done();
                    },
                  ),
                ),
              for (final c in cases)
                FadeIn(
                  child: _CaseCard(
                    name: c.name,
                    reason: context.tr(c.reasonKey),
                    onApprove: () {
                      ref.read(adminCasesProvider.notifier).decide(c.id, true);
                      done();
                    },
                    onReject: () {
                      ref
                          .read(adminCasesProvider.notifier)
                          .decide(c.id, false);
                      done();
                    },
                  ),
                ),
            ],
          );
  }
}

/// مع Supabase: طلبات التوثيق الحقيقية
class _RemoteAdmin extends ConsumerWidget {
  const _RemoteAdmin();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(pendingVerificationsProvider);
    Future<void> refresh() async => ref.invalidate(pendingVerificationsProvider);

    return data.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.tr('tAdminLoadError'), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: refresh,
                child: Text(context.tr('tRetry')),
              ),
            ],
          ),
        ),
      ),
      data: (list) => RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            if (list.isEmpty) ...[
              const SizedBox(height: 120),
              EmptyState(
                icon: Icons.fact_check_outlined,
                text: context.tr('tAdminEmpty'),
              ),
            ],
            for (final r in list)
              _RequestCard(key: ValueKey(r.teacherId), request: r),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends ConsumerStatefulWidget {
  final PendingVerification request;
  const _RequestCard({super.key, required this.request});

  @override
  ConsumerState<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends ConsumerState<_RequestCard> {
  static const _labels = ['tDocUniversity', 'tDocId', 'tDocPro'];
  static const _reasons = [
    'tReasonBlurry',
    'tReasonMismatch',
    'tReasonDuplicate',
  ];

  bool _busy = false;

  void _show(String key) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.tr(key))));

  Future<void> _open(String path) async {
    final url = await ref.read(verificationRepositoryProvider).docUrl(path);
    final ok = url != null && await launchUrl(Uri.parse(url));
    if (!ok && mounted) _show('errGeneric');
  }

  Future<void> _decide(bool approve, [String? reason]) async {
    setState(() => _busy = true);
    final ok = await ref.read(verificationRepositoryProvider).review(
          widget.request.teacherId,
          approve: approve,
          reason: reason,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    _show(ok ? 'tDecided' : 'errGeneric');
    if (ok) ref.invalidate(pendingVerificationsProvider);
  }

  Future<void> _reject() async {
    // نحفظ مفتاح السبب حتى يظهر للأستاذ بلغته
    final reason = await showDialog<String>(
      context: context,
      builder: (dialog) => SimpleDialog(
        title: Text(context.tr('tRejectReasonLabel')),
        children: [
          for (final key in _reasons)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, key),
              child: Text(context.tr(key)),
            ),
        ],
      ),
    );
    if (reason != null && mounted) await _decide(false, reason);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            r.name.isEmpty ? '-' : r.name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          Text(r.email, style: TextStyle(fontSize: 12, color: context.subText)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < r.paths.length; i++)
                ActionChip(
                  avatar: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(context.tr(_labels[i])),
                  onPressed: () => _open(r.paths[i]),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : _reject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  child: Text(context.tr('tReject')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: _busy ? null : () => _decide(true),
                  child: Text(context.tr('tApprove')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CaseCard extends StatelessWidget {
  final String name;
  final String reason;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _CaseCard({
    required this.name,
    required this.reason,
    required this.onApprove,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.warning,
                size: 18,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  reason,
                  style: TextStyle(fontSize: 12.5, color: context.subText),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onReject,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                  ),
                  child: Text(context.tr('tReject')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: onApprove,
                  child: Text(context.tr('tApprove')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}