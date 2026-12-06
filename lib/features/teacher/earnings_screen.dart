import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/teacher_provider.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

String _date(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year}';
}

/// الشاشة 29: الأرباح والمدفوعات
class EarningsScreen extends ConsumerWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(availableBalanceProvider);
    final payouts = ref.watch(payoutsProvider);
    final cur = context.tr('currency');
    final primary = Theme.of(context).colorScheme.primary;
    final platform = totalGrossSales * platformSharePercent ~/ 100;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tNavEarnings')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [primary, Color.lerp(primary, Colors.black, 0.3)!],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('tAvailable'),
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatAmount(balance)} $cur',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: balance >= minPayout
                        ? () => _openPayoutSheet(context)
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.white24,
                      disabledForegroundColor: Colors.white54,
                    ),
                    child: Text(context.tr('tRequestPayout')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              children: [
                _Row(context.tr('tTotalSales'),
                    '${formatAmount(totalGrossSales)} $cur'),
                Divider(height: 1, color: context.borderColor),
                _Row(
                  context
                      .tr('tPlatformShare')
                      .replaceAll('{n}', '$platformSharePercent'),
                  '- ${formatAmount(platform)} $cur',
                  valueColor: AppColors.error,
                ),
                Divider(height: 1, color: context.borderColor),
                _Row(
                  context
                      .tr('tYourShare')
                      .replaceAll('{n}', '${100 - platformSharePercent}'),
                  '${formatAmount(teacherNetTotal)} $cur',
                  valueColor: AppColors.success,
                  bold: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            context.tr('tPayoutHistory'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          for (final p in payouts) ...[
            _PayoutTile(payout: p),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  void _openPayoutSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _PayoutSheet(),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  const _Row(this.label, this.value, {this.valueColor, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: context.subText),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              fontSize: 14,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _PayoutTile extends StatelessWidget {
  final Payout payout;
  const _PayoutTile({required this.payout});

  @override
  Widget build(BuildContext context) {
    final color = payout.paid ? AppColors.success : AppColors.warning;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.north_east_rounded, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${formatAmount(payout.amount)} ${context.tr('currency')}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _date(payout.createdMs),
                  style: TextStyle(fontSize: 12, color: context.subText),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              context.tr(payout.paid ? 'tPayoutPaid' : 'tPayoutPending'),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PayoutSheet extends ConsumerStatefulWidget {
  const _PayoutSheet();

  @override
  ConsumerState<_PayoutSheet> createState() => _PayoutSheetState();
}

class _PayoutSheetState extends ConsumerState<_PayoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _account = TextEditingController();
  String _method = 'BaridiMob';

  @override
  void dispose() {
    _amount.dispose();
    _account.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final message = context.tr('tPayoutSent');
    ref.read(payoutsProvider.notifier).request(int.parse(_amount.text.trim()));
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final balance = ref.watch(availableBalanceProvider);
    final methods = ['BaridiMob', 'CCP', context.tr('tMethodBank')];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.tr('tRequestPayout'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context
                    .tr('tMinPayout')
                    .replaceAll('{n}', formatAmount(minPayout)),
                style: TextStyle(fontSize: 12, color: context.subText),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amount,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(hintText: context.tr('tAmount')),
                validator: (v) {
                  final n = int.tryParse((v ?? '').trim());
                  if (n == null) return context.tr('errRequired');
                  if (n < minPayout) {
                    return context
                        .tr('tMinPayout')
                        .replaceAll('{n}', formatAmount(minPayout));
                  }
                  if (n > balance) return context.tr('tAmountTooHigh');
                  return null;
                },
              ),
              const SizedBox(height: 14),
              Text(
                context.tr('tPayoutMethod'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final m in methods)
                    ChoiceChip(
                      label: Text(m),
                      selected: _method == m,
                      onSelected: (_) => setState(() => _method = m),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _account,
                keyboardType: TextInputType.number,
                decoration:
                    InputDecoration(hintText: context.tr('tPayoutAccount')),
                validator: (v) => (v == null || v.trim().length < 6)
                    ? context.tr('errRequired')
                    : null,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  child: Text(context.tr('tRequestPayout')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}