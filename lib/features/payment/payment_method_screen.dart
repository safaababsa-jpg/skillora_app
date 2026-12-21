import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';

/// وسائل الدفع الجزائرية
class PaymentMethod {
  final String id;
  final String nameKey;
  final String descKey;
  final String badge; // نص قصير بدل الشعار الرسمي
  final Color color;

  const PaymentMethod({
    required this.id,
    required this.nameKey,
    required this.descKey,
    required this.badge,
    required this.color,
  });
}

const paymentMethods = <PaymentMethod>[
  PaymentMethod(
    id: 'cib',
    nameKey: 'cibName',
    descKey: 'cibDesc',
    badge: 'CIB',
    color: Color(0xFF0B7A3E),
  ),
  PaymentMethod(
    id: 'edahabia',
    nameKey: 'edahabiaName',
    descKey: 'edahabiaDesc',
    badge: 'ED',
    color: Color(0xFFB7791F),
  ),
  PaymentMethod(
    id: 'baridimob',
    nameKey: 'baridimobName',
    descKey: 'baridimobDesc',
    badge: 'BM',
    color: Color(0xFF1E4FA3),
  ),
];

String paymentNameKey(String id) => paymentMethods
    .firstWhere((m) => m.id == id, orElse: () => paymentMethods.first)
    .nameKey;

/// الشاشة 18: اختيار وسيلة الدفع
class PaymentMethodScreen extends ConsumerStatefulWidget {
  final String courseId;
  const PaymentMethodScreen({super.key, required this.courseId});

  @override
  ConsumerState<PaymentMethodScreen> createState() =>
      _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends ConsumerState<PaymentMethodScreen> {
  String _method = 'cib';
  bool _busy = false;

  /// محاكاة الدفع. عند الربط الحقيقي نستدعي بوابة الدفع،
  /// وتأكيد الدفع يصل تلقائياً من السيرفر.
  Future<void> _pay() async {
    setState(() => _busy = true);
    await Future.delayed(const Duration(milliseconds: 1800));
    if (!mounted) return;
    final ok = await ref
        .read(learningProvider.notifier)
        .purchase(widget.courseId, method: _method);
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.tr('errGeneric'))),
      );
      return;
    }
    context.go('/payment-success/${widget.courseId}?m=$_method');
  }

  @override
  Widget build(BuildContext context) {
    final course = courseById(widget.courseId);
    final primary = Theme.of(context).colorScheme.primary;

    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          leading: _busy
              ? const SizedBox.shrink()
              : AppBackButton(fallback: '/checkout/${course.id}'),
          title: Text(context.tr('choosePayment')),
        ),
        body: Stack(
          children: [
            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        for (final m in paymentMethods) ...[
                          InkWell(
                            onTap: _busy
                                ? null
                                : () => setState(() => _method = m.id),
                            borderRadius: BorderRadius.circular(16),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: _method == m.id
                                    ? primary.withValues(alpha: 0.07)
                                    : context.cardColor,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _method == m.id
                                      ? primary
                                      : context.borderColor,
                                  width: _method == m.id ? 2 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 44,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: m.color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      m.badge,
                                      style: TextStyle(
                                        color: m.color,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context.tr(m.nameKey),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          context.tr(m.descKey),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: context.subText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    _method == m.id
                                        ? Icons.radio_button_checked_rounded
                                        : Icons.radio_button_off_rounded,
                                    color: _method == m.id
                                        ? AppColors.accent
                                        : context.borderColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: ElevatedButton(
                      onPressed: _busy ? null : _pay,
                      child: Text(
                        context
                            .tr('payAmount')
                            .replaceAll('{n}', '${course.price}')
                            .replaceAll('{c}', context.tr('currency')),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_busy)
              Positioned.fill(
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: 0.45),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 16),
                          Text(
                            context.tr('processing'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}