import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشتان 21 و 22: دوراتي (قيد التعلم) + الشهادات
class MyCoursesScreen extends ConsumerStatefulWidget {
  const MyCoursesScreen({super.key});

  @override
  ConsumerState<MyCoursesScreen> createState() => _MyCoursesScreenState();
}

class _MyCoursesScreenState extends ConsumerState<MyCoursesScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final learning = ref.watch(learningProvider);
    final mine = knownCourses.where((c) => learning.isPurchased(c.id)).toList();
    final inProgress =
        mine.where((c) => !learning.isCompleted(c.id)).toList();
    final certs = mine.where((c) => learning.isCompleted(c.id)).toList();
    final list = _tab == 0 ? inProgress : certs;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('navMyCourses')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(
                    value: 0,
                    label: Text(context.tr('inProgress')),
                  ),
                  ButtonSegment(
                    value: 1,
                    label: Text(context.tr('certificates')),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? _Empty(
                    icon: _tab == 0
                        ? Icons.play_circle_outline_rounded
                        : Icons.workspace_premium_outlined,
                    text: context.tr(
                      _tab == 0 ? 'noCoursesYet' : 'noCertsYet',
                    ),
                    showBrowse: _tab == 0 || mine.isEmpty,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _tab == 0
                        ? _ProgressTile(
                            course: list[i],
                            progress: learning.progress(list[i].id),
                          )
                        : _CertTile(course: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ProgressTile extends StatelessWidget {
  final Course course;
  final double progress;
  const _ProgressTile({required this.course, required this.progress});

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();
    return InkWell(
      onTap: () => context.push('/progress/${course.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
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
              width: 80,
              height: 80,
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
                  const SizedBox(height: 2),
                  Text(
                    course.teacher,
                    style: TextStyle(fontSize: 12, color: context.subText),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            color: AppColors.accent,
                            backgroundColor: context.borderColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$percent%',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CertTile extends StatelessWidget {
  final Course course;
  const _CertTile({required this.course});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/certificate/${course.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: AppColors.accent,
                size: 30,
              ),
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
                  const SizedBox(height: 2),
                  Text(
                    context.tr('certTitle'),
                    style: TextStyle(fontSize: 12, color: context.subText),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: context.subText),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool showBrowse;
  const _Empty({
    required this.icon,
    required this.text,
    required this.showBrowse,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: context.subText),
            const SizedBox(height: 12),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.subText),
            ),
            if (showBrowse) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 220,
                child: ElevatedButton(
                  onPressed: () => context.go('/home'),
                  child: Text(context.tr('browseCourses')),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}