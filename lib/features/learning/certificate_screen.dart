import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/widgets/app_back_button.dart';

/// الشاشة 22: شهادة إتمام الدورة
class CertificateScreen extends ConsumerWidget {
  final String courseId;
  const CertificateScreen({super.key, required this.courseId});

  // ألوان الورقة ثابتة في المودين (مثل شهادة مطبوعة)
  static const _paper = Color(0xFFFFFBF0);
  static const _navy = Color(0xFF0B2F6B);
  static const _gold = Color(0xFFC9962B);

  String _date() {
    final d = DateTime.now();
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final course = courseById(courseId);
    final done = ref.watch(learningProvider).isCompleted(course.id);
    final certNo = 'SKL-${DateTime.now().year}-${course.id.padLeft(4, '0')}';

    void soon() => ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr('comingSoon'))));

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/my-courses'),
        title: Text(context.tr('certTitle')),
      ),
      body: SafeArea(
        child: done
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: _gold,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        color: _paper,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: _gold, width: 1.5),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'Skillora',
                            style: TextStyle(
                              color: _navy,
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Icon(
                            Icons.workspace_premium_rounded,
                            color: _gold,
                            size: 56,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            context.tr('certTitle'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _navy,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            context.tr('certGivenTo'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF6B7690),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            mockUserName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _navy,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.tr('certForCompleting'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFF6B7690),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            course.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFD96C0E),
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const Divider(color: _gold, height: 1),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _Meta(
                                  label: context.tr('certDate'),
                                  value: _date(),
                                ),
                              ),
                              Expanded(
                                child: _Meta(
                                  label: context.tr('certNo'),
                                  value: certNo,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            course.teacher,
                            style: const TextStyle(
                              color: _navy,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: soon,
                          icon: const Icon(Icons.share_rounded, size: 20),
                          label: Text(context.tr('share')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: soon,
                          icon: const Icon(Icons.download_rounded, size: 20),
                          label: Text(context.tr('downloadPdf')),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Center(child: Text(context.tr('noCertsYet'))),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  final String label;
  final String value;
  const _Meta({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(color: Color(0xFF6B7690), fontSize: 11),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            color: Color(0xFF0B2F6B),
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ],
    );
  }
}