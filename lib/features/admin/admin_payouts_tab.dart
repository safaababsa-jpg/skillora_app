import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/repositories/admin_payouts_repository.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/state_widgets.dart';

/// تبويب طلبات السحب في لوحة الإدارة
class AdminPayoutsTab extends ConsumerWidget {
  const AdminPayoutsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(pendingPayoutsProvider);
    Future<void> refresh() async => ref.invalidate(pendingPayoutsProvider);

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
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            if (list.isEmpty) ...[
              const SizedBox(height: 120),
              EmptyState(
                icon: Icons.payments_outlined,
                text: context.tr('tNoPayouts'),
              ),
            ],
            for (final p in list) _PayoutCard(key: ValueKey(p.id), payout: p),
          ],
        ),
      ),
    );
  }
}

class _PayoutCard extends ConsumerStatefulWidget {
  final PendingPayout payout;
  const _PayoutCard({super.key, required this.payout});

  @override
  ConsumerState<_PayoutCard> createState() => _PayoutCardState();
}

class _PayoutCardState extends ConsumerState<_PayoutCard> {
  bool _busy = false;

  String get _method => switch (widget.payout.method) {
        'baridimob' => 'BaridiMob',
        'ccp' => 'CCP',
        _ => context.tr('tMethodBank'),
      };

  String get _amount =>
      '${formatAmount(widget.payout.amount)} ${context.tr('currency')}';

  void _show(String key) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.tr(key))));

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.payout.account));
    if (mounted) _show('tCopied');
  }

  /// القرار نهائي، لذلك نطلب التأكيد
  Future<void> _decide(bool paid) async {
    final question = context
        .tr(paid ? 'tConfirmPaid' : 'tConfirmRejectPayout')
        .replaceAll('{amount}', _amount)
        .replaceAll('{name}', widget.payout.name);
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: Text(context.tr(paid ? 'tMarkPaid' : 'tReject')),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;

    setState(() => _busy = true);
    final ok = await ref
        .read(adminPayoutsRepositoryProvider)
        .review(widget.payout.id, paid: paid);
    if (!mounted) return;
    setState(() => _busy = false);
    _show(ok ? 'tDecided' : 'errGeneric');
    ref.invalidate(pendingPayoutsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.payout;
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
            _amount,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            p.name.isEmpty ? '-' : p.name,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          Text(p.email, style: TextStyle(fontSize: 12, color: context.subText)),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$_method · ${p.account}',
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy_rounded, size: 18),
                onPressed: _copy,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _busy ? null : () => _decide(false),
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
                  child: Text(context.tr('tMarkPaid')),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}