import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';

/// الشاشة 17: ملخص الطلب
class CheckoutScreen extends ConsumerWidget {
  final String courseId;
  const CheckoutScreen({super.key, required this.courseId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = courseById(courseId);
    final enrolled = ref.watch(learningProvider).isPurchased(course.id);
    final cur = context.tr('currency');
    final original = course.oldPrice ?? course.price;
    final discount = original - course.price;

    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(fallback: '/course/${course.id}'),
        title: Text(context.tr('orderSummary')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // بطاقة الدورة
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
                            width: 84,
                            height: 84,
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
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  course.teacher,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.subText,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  context
                                      .tr('hoursLabel')
                                      .replaceAll('{n}', '${course.hours}'),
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
                    const SizedBox(height: 20),
                    // تفاصيل السعر
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Column(
                        children: [
                          _PriceLine(
                            label: context.tr('coursePrice'),
                            value: '$original $cur',
                          ),
                          if (discount > 0) ...[
                            const SizedBox(height: 10),
                            _PriceLine(
                              label: context.tr('discount'),
                              value: '- $discount $cur',
                              color: AppColors.success,
                            ),
                          ],
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1),
                          ),
                          _PriceLine(
                            label: context.tr('total'),
                            value: '${course.price} $cur',
                            bold: true,
                            color: AppColors.accent,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // ملاحظة الأمان
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.shield_rounded,
                            color: AppColors.success,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              context.tr('securePayment'),
                              style: const TextStyle(
                                fontSize: 12,
                                height: 1.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ElevatedButton(
                onPressed: () {
                  if (enrolled) {
                    context.go('/progress/${course.id}');
                  } else {
                    context.push('/payment-method/${course.id}');
                  }
                },
                child: Text(
                  context.tr(enrolled ? 'continueLearning' : 'proceedPay'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? color;

  const _PriceLine({
    required this.label,
    required this.value,
    this.bold = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 17 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
      color: color,
    );
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: style.copyWith(color: bold ? null : context.subText),
          ),
        ),
        Text(value, style: style),
      ],
    );
  }
}