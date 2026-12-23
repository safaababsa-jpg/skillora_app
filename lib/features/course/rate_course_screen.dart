import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/providers/reviews_provider.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشة 25: تقييم الدورة (نجوم + تعليق) - للمشترين فقط
class RateCourseScreen extends ConsumerStatefulWidget {
  final String courseId;
  const RateCourseScreen({super.key, required this.courseId});

  @override
  ConsumerState<RateCourseScreen> createState() => _RateCourseScreenState();
}

class _RateCourseScreenState extends ConsumerState<RateCourseScreen> {
  final _comment = TextEditingController();
  int _stars = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final old = ref.read(reviewsProvider)[widget.courseId];
    if (old != null) {
      _stars = old.stars;
      _comment.text = old.comment;
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final messenger = ScaffoldMessenger.of(context);
    if (_stars == 0) {
      messenger.showSnackBar(SnackBar(content: Text(context.tr('pickStars'))));
      return;
    }
    setState(() => _busy = true);
    final ok = await ref
        .read(reviewsProvider.notifier)
        .submit(widget.courseId, _stars, _comment.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) {
      messenger.showSnackBar(SnackBar(content: Text(context.tr('errGeneric'))));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(context.tr('reviewThanks'))));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/course/${widget.courseId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final course = courseById(widget.courseId);
    final purchased = ref.watch(learningProvider).isPurchased(course.id);
    final hasReview = ref.watch(reviewsProvider).containsKey(course.id);

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(fallback: '/course/${course.id}'),
        title: Text(context.tr('rateCourse')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: !purchased
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        size: 64, color: context.subText),
                    const SizedBox(height: 12),
                    Text(
                      context.tr('reviewBuyersOnly'),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: context.subText),
                    ),
                  ],
                ),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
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
                          width: 64,
                          height: 64,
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
                              const SizedBox(height: 3),
                              Text(
                                course.teacher,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.subText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    context.tr('yourRating'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          iconSize: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          onPressed: () => setState(() => _stars = i),
                          icon: Icon(
                            i <= _stars
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: AppColors.star,
                          ),
                        ),
                    ],
                  ),
                  SizedBox(
                    height: 24,
                    child: Center(
                      child: Text(
                        _stars == 0 ? '' : context.tr('ratingLabel$_stars'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _comment,
                    maxLines: 5,
                    maxLength: 300,
                    textInputAction: TextInputAction.newline,
                    decoration: InputDecoration(
                      hintText: context.tr('writeComment'),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const ButtonSpinner()
                        : Text(
                            context.tr(
                              hasReview ? 'updateReview' : 'submitReview',
                            ),
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}