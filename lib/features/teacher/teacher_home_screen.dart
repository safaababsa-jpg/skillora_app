import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/teacher_provider.dart';
import '../../core/providers/teacher_stats_provider.dart';
import '../../core/providers/notifications_provider.dart';
import '../../core/repositories/teacher_repository.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/providers/verification_provider.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/simple_line_chart.dart';
import 'teacher_courses_screen.dart';

/// الشاشة 26: لوحة الأستاذ - الرئيسية
class TeacherHomeScreen extends ConsumerWidget {
  const TeacherHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(teacherCoursesProvider);
    final stats = ref.watch(teacherStatsProvider);
    final remote = ref.read(teacherRepositoryProvider).isRemote;
    // السيرفر: عدد الطلاب الحقيقي. التجريبي: مجموع أرقام الدورات التجريبية.
    final students =
        remote ? stats.students : list.fold<int>(0, (a, c) => a + c.students);
    final cur = context.tr('currency');
    final verif = ref.watch(verificationProvider).status;
    final userName = ref.watch(authRepositoryProvider).currentName ?? mockUserName;
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tNavHome')),
        actions: const [
          _NotificationsBell(),
          LanguageButton(),
          ThemeButton(),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => Future.wait([
          ref.read(teacherStatsProvider.notifier).refreshFromServer(),
          ref.read(teacherCoursesProvider.notifier).refreshFromServer(),
        ]),
        child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            context.tr('tHello').replaceAll('{n}', userName),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('tWelcomeSub'),
            style: TextStyle(fontSize: 13, color: context.subText),
          ),
          const SizedBox(height: 16),
          if (verif != VerifStatus.approved) ...[
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => context.push('/teacher/verify'),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.warning.withValues(alpha: 0.4),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        verif == VerifStatus.none
                            ? context.tr('tVerifyBannerNone')
                            : context.tr(verifLabelKey(verif)),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: context.subText),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.video_library_rounded,
                  color: primary,
                  value: '${list.length}',
                  label: context.tr('statCourses'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.groups_rounded,
                  color: AppColors.success,
                  value: formatAmount(students),
                  label: context.tr('tStatStudents'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.payments_rounded,
                  color: AppColors.accent,
                  value: '${formatAmount(stats.net30)} $cur',
                  label: context.tr('tStatEarnings'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr('tChartTitle'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 14),
                SimpleLineChart(values: stats.daily, color: primary),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/teacher/create'),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('tCreateCourse')),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('tYourCourses'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => context.go('/teacher/courses'),
                child: Text(context.tr('seeAll')),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (final c in list.take(3)) ...[
            TeacherCourseTile(course: c),
            const SizedBox(height: 10),
          ],
        ],
      ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: context.subText),
          ),
        ],
      ),
    );
  }
}

/// جرس الإشعارات مع عدد غير المقروء
class _NotificationsBell extends ConsumerWidget {
  const _NotificationsBell();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(unreadCountProvider);
    return IconButton(
      onPressed: () => context.push('/teacher/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}