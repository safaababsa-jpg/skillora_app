import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/providers/reviews_provider.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/lesson_widgets.dart';

/// الشاشة 11 + 13: تفاصيل الدورة ومحتواها
class CourseDetailsScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailsScreen({super.key, required this.courseId});

  @override
  State<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends State<CourseDetailsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final course = courseById(widget.courseId);
    final chapters = chaptersFor(course.id);
    final lessonsCount = chapters.fold<int>(0, (s, c) => s + c.lessons.length);

    return Scaffold(
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(course: course),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          course.title,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          course.teacher,
                          style: TextStyle(color: context.subText),
                        ),
                        const SizedBox(height: 10),
                        RatingRow(
                          rating: course.rating,
                          reviews: course.reviews,
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            _Stat(
                              icon: Icons.ondemand_video_rounded,
                              text: context
                                  .tr('lessonsLabel')
                                  .replaceAll('{n}', '$lessonsCount'),
                            ),
                            _Stat(
                              icon: Icons.schedule_rounded,
                              text: context
                                  .tr('hoursLabel')
                                  .replaceAll('{n}', '${course.hours}'),
                            ),
                            _Stat(
                              icon: Icons.workspace_premium_rounded,
                              text: context.tr('certificate'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<int>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment(
                                value: 0,
                                label: Text(context.tr('tabAbout')),
                              ),
                              ButtonSegment(
                                value: 1,
                                label: Text(context.tr('tabContent')),
                              ),
                              ButtonSegment(
                                value: 2,
                                label: Text(context.tr('tabTeacher')),
                              ),
                            ],
                            selected: {_tab},
                            onSelectionChanged: (s) =>
                                setState(() => _tab = s.first),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_tab == 0) _AboutTab(course: course),
                        if (_tab == 1)
                          _ContentTab(course: course, chapters: chapters),
                        if (_tab == 2) _TeacherTab(course: course),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _BottomBar(course: course),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final Course course;
  const _Header({required this.course});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CourseThumb(
            categoryId: course.categoryId,
            coverUrl: course.coverUrl,
            width: double.infinity,
            height: 230,
            radius: 0,
          ),
          SafeArea(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    shape: BoxShape.circle,
                  ),
                  child: const AppBackButton(
                    color: Colors.white,
                    fallback: '/home',
                  ),
                ),
              ),
            ),
          ),
          // معاينة مجانية
          Align(
            alignment: AlignmentDirectional.bottomEnd,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: InkWell(
                onTap: () => context.push('/lesson/${course.id}/l1'),
                customBorder: const CircleBorder(),
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 34,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Stat({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _AboutTab extends StatelessWidget {
  final Course course;
  const _AboutTab({required this.course});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('aboutDefault'),
          style: const TextStyle(height: 1.7),
        ),
        const SizedBox(height: 20),
        Text(
          context.tr('whatYouGet'),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        const SizedBox(height: 12),
        for (final k in const ['incVideos', 'incPdf', 'incLive', 'incCert'])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(context.tr(k))),
              ],
            ),
          ),
        const SizedBox(height: 10),
        _RateCard(course: course),
      ],
    );
  }
}

/// تقييم الدورة: للمشترين فقط (نجوم + تعليق)
class _RateCard extends ConsumerWidget {
  final Course course;
  const _RateCard({required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final purchased = ref.watch(learningProvider).isPurchased(course.id);
    final review = ref.watch(reviewsProvider)[course.id];

    Widget content;
    if (!purchased) {
      content = Row(
        children: [
          Icon(Icons.lock_outline_rounded, size: 18, color: context.subText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.tr('reviewBuyersOnly'),
              style: TextStyle(fontSize: 12.5, color: context.subText),
            ),
          ),
        ],
      );
    } else if (review == null) {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('rateCourse'),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/rate/${course.id}'),
              icon: const Icon(Icons.star_rounded, color: AppColors.star),
              label: Text(context.tr('rateCourse')),
            ),
          ),
        ],
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('myReview'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              for (var i = 1; i <= 5; i++)
                Icon(
                  i <= review.stars
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: AppColors.star,
                  size: 20,
                ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.comment, style: const TextStyle(height: 1.6)),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => context.push('/rate/${course.id}'),
              child: Text(context.tr('updateReview')),
            ),
          ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: content,
    );
  }
}

class _ContentTab extends StatelessWidget {
  final Course course;
  final List<Chapter> chapters;
  const _ContentTab({required this.course, required this.chapters});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final ch in chapters)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: context.cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: context.borderColor),
            ),
            child: ExpansionTile(
              initiallyExpanded: ch == chapters.first,
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                ch.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              children: [
                for (final l in ch.lessons)
                  LessonListTile(course: course, lesson: l),
              ],
            ),
          ),
      ],
    );
  }
}

class _TeacherTab extends StatelessWidget {
  final Course course;
  const _TeacherTab({required this.course});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final count = courses.where((c) => c.teacher == course.teacher).length;

    return Row(
      children: [
        CircleAvatar(
          radius: 34,
          backgroundColor: primary.withValues(alpha: 0.12),
          child: Icon(Icons.person_rounded, size: 38, color: primary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                course.teacher,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.verified_rounded,
                    color: AppColors.success,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.tr('verifiedTeacher'),
                    style: const TextStyle(
                      color: AppColors.success,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('coursesCount').replaceAll('{n}', '$count'),
                style: TextStyle(fontSize: 12, color: context.subText),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EnrolledBar extends StatelessWidget {
  final Course course;
  const _EnrolledBar({required this.course});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: context.borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            const Icon(Icons.verified_rounded, color: AppColors.success),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.tr('alreadyEnrolled'),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => context.push('/progress/${course.id}'),
                child: Text(context.tr('continueLearning')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends ConsumerWidget {
  final Course course;
  const _BottomBar({required this.course});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(learningProvider).isPurchased(course.id)) {
      return _EnrolledBar(course: course);
    }
    final cur = context.tr('currency');
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: context.borderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${course.price} $cur',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accent,
                  ),
                ),
                if (course.oldPrice != null)
                  Text(
                    '${course.oldPrice}',
                    style: TextStyle(
                      fontSize: 12,
                      color: context.subText,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: () => context.push('/checkout/${course.id}'),
                child: Text(context.tr('subscribeNow')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}