import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/course_widgets.dart';
import 'payment_method_screen.dart';

/// الشاشة 19: نجاح الدفع
class PaymentSuccessScreen extends StatefulWidget {
  final String courseId;
  final String method;
  const PaymentSuccessScreen({
    super.key,
    required this.courseId,
    required this.method,
  });

  @override
  State<PaymentSuccessScreen> createState() => _PaymentSuccessScreenState();
}

class _PaymentSuccessScreenState extends State<PaymentSuccessScreen> {
  // رقم طلب تجريبي (يأتي من السيرفر لاحقاً)
  late final String _orderNo =
      'SK-${(DateTime.now().millisecondsSinceEpoch % 900000 + 100000)}';

  @override
  Widget build(BuildContext context) {
    final course = courseById(widget.courseId);
    final cur = context.tr('currency');

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.elasticOut,
                  builder: (_, v, child) => Transform.scale(scale: v, child: child),
                  child: Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.success.withValues(alpha: 0.40),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 64,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  context.tr('paymentSuccess'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('paymentSuccessSub'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.subText),
                ),
                const SizedBox(height: 28),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: context.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    children: [
                      _Row(label: course.title, value: '${course.price} $cur', bold: true),
                      const Divider(height: 24),
                      _Row(
                        label: context.tr('paidWith'),
                        value: context.tr(paymentNameKey(widget.method)),
                      ),
                      const SizedBox(height: 10),
                      _Row(label: context.tr('orderNumber'), value: _orderNo),
                    ],
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: () => context.go('/progress/${widget.courseId}'),
                  child: Text(context.tr('startLearning')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _Row({required this.label, required this.value, this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? null : context.subText,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
            color: bold ? AppColors.accent : null,
          ),
        ),
      ],
    );
  }
}