import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/lesson_widgets.dart';

/// الشاشة 20: لوحة تعلم الطالب (تقدمي في الدورة)
class CourseProgressScreen extends ConsumerWidget {
  final String courseId;
  const CourseProgressScreen({super.key, required this.courseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = courseById(courseId);
    final learning = ref.watch(learningProvider);
    final chapters = chaptersFor(course.id);

    // غير مشترك
    if (!learning.isPurchased(course.id)) {
      return Scaffold(
        appBar: AppBar(
          leading: const AppBackButton(fallback: '/my-courses'),
          title: Text(context.tr('myProgress')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 56, color: context.subText),
                const SizedBox(height: 12),
                Text(
                  context.tr('notEnrolled'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => context.go('/course/${course.id}'),
                  child: Text(context.tr('subscribeNow')),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final progress = learning.progress(course.id);
    final percent = (progress * 100).round();
    final completed = learning.isCompleted(course.id);
    final total = totalLessons(course.id);

    // أول درس لم يكتمل بعد
    Lesson? next;
    for (final c in chapters) {
      for (final l in c.lessons) {
        if (!learning.isDone(course.id, l.id)) {
          next ??= l;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/my-courses'),
        title: Text(context.tr('myProgress')),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              course.title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              course.teacher,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.subText, fontSize: 13),
            ),
            const SizedBox(height: 24),
            Center(
              child: SizedBox(
                width: 168,
                height: 168,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 168,
                      height: 168,
                      child: CircularProgressIndicator(
                        value: 1,
                        strokeWidth: 14,
                        color: context.borderColor,
                      ),
                    ),
                    SizedBox(
                      width: 168,
                      height: 168,
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 700),
                        curve: Curves.easeOut,
                        builder: (_, v, __) => CircularProgressIndicator(
                          value: v,
                          strokeWidth: 14,
                          strokeCap: StrokeCap.round,
                          color: completed
                              ? AppColors.success
                              : AppColors.accent,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context
                  .tr('lessonsDone')
                  .replaceAll('{a}', '${learning.doneCount(course.id)}')
                  .replaceAll('{b}', '$total'),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.subText,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 20),
            if (completed)
              ElevatedButton.icon(
                onPressed: () => context.push('/certificate/${course.id}'),
                icon: const Icon(Icons.workspace_premium_rounded),
                label: Text(context.tr('getCertificate')),
              )
            else if (next != null)
              ElevatedButton(
                onPressed: () {
                  final lesson = next!;
                  ref
                      .read(learningProvider.notifier)
                      .completeLesson(course.id, lesson.id);
                  context.push('/lesson/${course.id}/${lesson.id}');
                },
                child: Text(context.tr('continueLearning')),
              ),
            const SizedBox(height: 24),
            for (final c in chapters) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 6, top: 6),
                child: Text(
                  c.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              for (final l in c.lessons)
                LessonListTile(
                  course: course,
                  lesson: l,
                  current: next?.id == l.id,
                ),
            ],
          ],
        ),
      ),
    );
  }
}