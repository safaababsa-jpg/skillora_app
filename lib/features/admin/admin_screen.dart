import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/verification_provider.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';

/// لوحة إدارة بسيطة: مراجعة الحالات المشبوهة فقط (القرار النهائي بشري)
class AdminScreen extends ConsumerWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cases =
        ref.watch(adminCasesProvider).where((c) => c.decision == 'pending');
    final verif = ref.watch(verificationProvider);
    final hasOwn = verif.status == VerifStatus.flagged;
    final empty = cases.isEmpty && !hasOwn;

    void done() => ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('tDecided'))));

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/teacher/profile'),
        title: Text(context.tr('tAdminTitle')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: empty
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