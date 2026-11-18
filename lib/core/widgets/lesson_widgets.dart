import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app_colors.dart';
import '../data/mock_data.dart';
import '../l10n/app_strings.dart';
import '../models/course.dart';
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
class LessonListTile extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final unlocked = isUnlocked(lesson);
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