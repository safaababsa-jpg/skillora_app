import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../app_colors.dart';
import '../data/mock_data.dart';
import '../l10n/app_strings.dart';
import '../models/course.dart';
import '../providers/learning_provider.dart';
import 'course_widgets.dart';

IconData lessonIcon(LessonType t) {
  switch (t) {
    case LessonType.video:
      return Icons.play_circle_rounded;
    case LessonType.pdf:
      return Icons.picture_as_pdf_rounded;
    case LessonType.live:
      return Icons.sensors_rounded;
  }
}

Color lessonColor(LessonType t) {
  switch (t) {
    case LessonType.video:
      return const Color(0xFF1E4FA3);
    case LessonType.pdf:
      return AppColors.error;
    case LessonType.live:
      return AppColors.accent;
  }
}

String lessonTypeLabel(BuildContext c, LessonType t) {
  switch (t) {
    case LessonType.video:
      return c.tr('typeVideo');
    case LessonType.pdf:
      return c.tr('typePdf');
    case LessonType.live:
      return c.tr('typeLive');
  }
}

String lessonSubtitle(BuildContext c, Lesson l) {
  final label = lessonTypeLabel(c, l.type);
  if (l.minutes <= 0) return label;
  final mins = c.tr('minShort').replaceAll('{n}', '${l.minutes}');
  return '$label • $mins';
}

/// سطر درس (يفتح الفيديو أو PDF أو البث حسب النوع)
class LessonListTile extends ConsumerWidget {
  final Course course;
  final Lesson lesson;
  final bool current;
  final bool replace;

  const LessonListTile({
    super.key,
    required this.course,
    required this.lesson,
    this.current = false,
    this.replace = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learning = ref.watch(learningProvider);
    final purchased = learning.isPurchased(course.id);
    final done = learning.isDone(course.id, lesson.id);
    final unlocked = isUnlocked(lesson, purchased: purchased);
    final color = lessonColor(lesson.type);
    final primary = Theme.of(context).colorScheme.primary;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        if (!unlocked) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('lockedMsg'))),
          );
          return;
        }
        if (purchased) {
          ref
              .read(learningProvider.notifier)
              .completeLesson(course.id, lesson.id);
        }
        final path = '/lesson/${course.id}/${lesson.id}';
        if (replace) {
          context.pushReplacement(path);
        } else {
          context.push(path);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: current ? Border.all(color: primary, width: 1.5) : null,
          color: current ? primary.withValues(alpha: 0.06) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(lessonIcon(lesson.type), color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    lesson.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    lessonSubtitle(context, lesson),
                    style: TextStyle(fontSize: 11, color: context.subText),
                  ),
                ],
              ),
            ),
            if (done)
              const Icon(
                Icons.check_circle_rounded,
                size: 22,
                color: AppColors.success,
              )
            else
              Icon(
                unlocked ? Icons.chevron_right_rounded : Icons.lock_rounded,
                size: unlocked ? 22 : 18,
                color: context.subText,
              ),
          ],
        ),
      ),
    );
  }
}