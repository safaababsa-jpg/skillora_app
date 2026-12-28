import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/teacher_provider.dart';
import '../../core/repositories/verification_repository.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';

/// دورات الأستاذ + زر إنشاء دورة
class TeacherCoursesScreen extends ConsumerWidget {
  const TeacherCoursesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(teacherCoursesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('navMyCourses')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/teacher/create'),
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: Text(context.tr('tCreateCourse')),
      ),
      body: list.isEmpty
          ? EmptyState(
              icon: Icons.video_library_outlined,
              text: context.tr('tNoCourses'),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => TeacherCourseTile(course: list[i]),
            ),
    );
  }
}

class TeacherCourseTile extends ConsumerWidget {
  final TeacherCourse course;
  const TeacherCourseTile({super.key, required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = course.published ? AppColors.success : AppColors.warning;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          CourseThumb(
            categoryId: course.categoryId,
            coverUrl: course.coverUrl,
            width: 72,
            height: 72,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context
                      .tr('tStudentsCount')
                      .replaceAll('{n}', '${course.students}'),
                  style: TextStyle(fontSize: 12, color: context.subText),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      '${formatAmount(course.price)} ${context.tr('currency')}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        context.tr(course.published ? 'tPublished' : 'tDraft'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: context.tr('tEditCourse'),
            icon: const Icon(Icons.edit_outlined, size: 22),
            onPressed: () => context.push('/teacher/edit/${course.id}'),
          ),
          Switch(
            value: course.published,
            onChanged: (publish) async {
              final verif = ref.read(verificationRepositoryProvider);
              if (publish && verif.isRemote) {
                final info = await verif.fetchMine();
                if (!context.mounted) return;
                if (info != null && info.status != 'approved') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(context.tr('tNeedVerification'))),
                  );
                  return;
                }
              }
              final ok = await ref
                  .read(teacherCoursesProvider.notifier)
                  .togglePublished(course.id);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(context.tr('errGeneric'))),
                );
              }
            },
          ),
        ],
      ),
    );
  }
}