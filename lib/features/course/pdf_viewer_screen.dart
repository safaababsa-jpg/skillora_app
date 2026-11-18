import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';

/// الشاشة 15: ملف PDF بعلامة مائية باسم المشتري
/// (صفحات تجريبية - نعرض ملفات حقيقية لاحقاً بدون زر تحميل)
class PdfViewerScreen extends StatelessWidget {
  final Course course;
  final Lesson lesson;
  const PdfViewerScreen({super.key, required this.course, required this.lesson});

  static const _pages = 3;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(fallback: '/course/${course.id}'),
        title: Text(lesson.title),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.shield_rounded,
                  color: AppColors.success,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr('watermarkNote'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: context.isDark
                        ? AppColors.darkSurface
                        : const Color(0xFFEEF2F8),
                  ),
                ),
                Positioned.fill(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _pages,
                    itemBuilder: (_, p) => _PaperPage(
                      title: lesson.title,
                      number: p + 1,
                      total: _pages,
                    ),
                  ),
                ),
                // العلامة المائية فوق كل الصفحات
                const Positioned.fill(
                  child: _Watermark(text: '$mockUserName • $mockUserEmail'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperPage extends StatelessWidget {
  final String title;
  final int number;
  final int total;
  const _PaperPage({
    required this.title,
    required this.number,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 480,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 14,
            width: 170,
            decoration: BoxDecoration(
              color: const Color(0xFF0B2F6B),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 22),
          for (var i = 0; i < 14; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: Container(
                height: 7,
                width: i % 4 == 3 ? 140.0 : double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E9F2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          const Spacer(),
          Align(
            alignment: Alignment.center,
            child: Text(
              '$number / $total',
              style: const TextStyle(color: Colors.black45, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

/// نص مائل مكرر يغطي الشاشة (لا يمنع اللمس)
class _Watermark extends StatelessWidget {
  final String text;
  const _Watermark({required this.text});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRect(
        child: OverflowBox(
          maxWidth: double.infinity,
          maxHeight: double.infinity,
          child: Transform.rotate(
            angle: -0.5,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                16,
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 26),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(
                      5,
                      (c) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 26),
                        child: Text(
                          text,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Colors.black.withValues(alpha: 0.10),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}