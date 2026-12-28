import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/verification_provider.dart';
import '../../core/repositories/verification_repository.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';

/// الشاشة 30: توثيق الأستاذ (شهادة جامعية + هوية + وثيقة مهنية)
class VerificationScreen extends ConsumerStatefulWidget {
  const VerificationScreen({super.key});

  @override
  ConsumerState<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends ConsumerState<VerificationScreen> {
  bool _busy = false;

  void _show(String key) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.tr(key))));

  Future<void> _pick(int i) async {
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Documents',
          extensions: ['jpg', 'jpeg', 'png', 'webp', 'pdf'],
          mimeTypes: [
            'image/jpeg',
            'image/png',
            'image/webp',
            'application/pdf',
          ],
          uniformTypeIdentifiers: ['public.image', 'com.adobe.pdf'],
        ),
      ],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    final ext = file.name.split('.').last.toLowerCase();
    if (!VerificationRepository.extensions.contains(ext)) {
      return _show('tDocBadType');
    }
    if (bytes.length > VerificationRepository.maxDocBytes) {
      return _show('tDocTooBig');
    }
    ref.read(verificationProvider.notifier).pickDocument(
          i,
          PickedDoc(bytes: bytes, ext: ext, name: file.name),
        );
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final ok = await ref.read(verificationProvider.notifier).submit();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) _show('errGeneric');
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(verificationProvider);
    final notifier = ref.read(verificationProvider.notifier);
    final remote = ref.read(verificationRepositoryProvider).isRemote;
    final docs = [
      (Icons.school_rounded, context.tr('tDocUniversity')),
      (Icons.badge_rounded, context.tr('tDocId')),
      (Icons.workspace_premium_rounded, context.tr('tDocPro')),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/teacher/profile'),
        title: Text(context.tr('tVerifyTitle')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (remote) await notifier.refreshFromServer();
        },
        child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: KeyedSubtree(
              key: ValueKey(v.status),
              child: _StatusCard(status: v.status),
            ),
          ),
          if (v.status == VerifStatus.rejected && v.rejectReason != null) ...[
            const SizedBox(height: 10),
            Text(
              '${context.tr('tRejectReasonLabel')} ${context.tr(v.rejectReason!)}',
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ],
          const SizedBox(height: 20),
          for (var i = 0; i < docs.length; i++) ...[
            _DocTile(
              icon: docs[i].$1,
              title: docs[i].$2,
              picked: v.docs[i],
              enabled: v.editable && !_busy,
              onTap: () => remote ? _pick(i) : notifier.togglePick(i),
            ),
            const SizedBox(height: 10),
          ],
          if (v.editable) ...[
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: v.allPicked && !_busy ? _submit : null,
              child: _busy
                  ? const ButtonSpinner()
                  : Text(context.tr('tSubmitVerify')),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            context.tr('tVerifyPrivacy'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: context.subText),
          ),
          if (kDebugMode && !remote && v.status == VerifStatus.review) ...[
            const SizedBox(height: 20),
            Text(
              context.tr('tSimulate'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: context.subText),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                ActionChip(
                  label: Text(context.tr('tVsApproved')),
                  onPressed: () => notifier.setStatus(VerifStatus.approved),
                ),
                ActionChip(
                  label: Text(context.tr('tVsFlagged')),
                  onPressed: () => notifier.setStatus(VerifStatus.flagged),
                ),
                ActionChip(
                  label: Text(context.tr('tVsRejected')),
                  onPressed: () => notifier.setStatus(VerifStatus.rejected),
                ),
              ],
            ),
          ],
        ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final VerifStatus status;
  const _StatusCard({required this.status});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final (icon, color, title, sub) = switch (status) {
      VerifStatus.none => (
          Icons.verified_user_outlined,
          primary,
          'tVerifyBannerNone',
          'tVerifyIntro',
        ),
      VerifStatus.review => (
          Icons.hourglass_top_rounded,
          AppColors.warning,
          'tVerifyReview',
          'tVerifyReviewSub',
        ),
      VerifStatus.approved => (
          Icons.verified_rounded,
          AppColors.success,
          'tVerifyApproved',
          'tVerifyApprovedSub',
        ),
      VerifStatus.flagged => (
          Icons.manage_search_rounded,
          AppColors.warning,
          'tVerifyFlagged',
          'tVerifyFlaggedSub',
        ),
      VerifStatus.rejected => (
          Icons.error_outline_rounded,
          AppColors.error,
          'tVerifyRejected',
          'tVerifyRejectedSub',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 38),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(title),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.tr(sub),
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.5,
                    color: context.subText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool picked;
  final bool enabled;
  final VoidCallback onTap;

  const _DocTile({
    required this.icon,
    required this.title,
    required this.picked,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: enabled ? onTap : null,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: picked ? AppColors.success : context.borderColor,
            width: picked ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.tr('tDocHint'),
                    style: TextStyle(fontSize: 11.5, color: context.subText),
                  ),
                ],
              ),
            ),
            Icon(
              picked
                  ? Icons.check_circle_rounded
                  : Icons.upload_file_rounded,
              color: picked ? AppColors.success : context.subText,
            ),
          ],
        ),
      ),
    );
  }
}