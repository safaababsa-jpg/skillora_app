import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../app_colors.dart';
import '../data/mock_data.dart';
import '../l10n/app_strings.dart';
import '../models/course.dart';

/// اختصارات للألوان حسب المود
extension ThemeColorsX on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get subText =>
      isDark ? AppColors.darkTextSecondary : AppColors.textSecondary;
  Color get borderColor => isDark ? AppColors.darkBorder : AppColors.border;
  Color get cardColor => isDark ? AppColors.darkSurface : Colors.white;
}

/// صورة الدورة (مؤقتاً تدرج لوني + أيقونة التصنيف)
class CourseThumb extends StatelessWidget {
  final String categoryId;
  final double? width;
  final double height;
  final double radius;
  final String? coverUrl; // إن وُجد تُعرض الصورة بدل الأيقونة

  const CourseThumb({
    super.key,
    required this.categoryId,
    this.coverUrl,
    this.width,
    this.height = 110,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final cat = categoryById(categoryId);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [cat.color, Color.lerp(cat.color, Colors.black, 0.35)!],
          ),
        ),
        child: (coverUrl != null && coverUrl!.isNotEmpty)
            ? Image.network(
                coverUrl!,
                fit: BoxFit.cover,
                width: width,
                height: height,
                // أثناء التحميل أو عند الفشل تظهر الخلفية المتدرجة
                errorBuilder: (_, __, ___) => _icon(cat),
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : _icon(cat),
              )
            : _icon(cat),
      ),
    );
  }

  Widget _icon(Category cat) {
    return Stack(
      children: [
        Positioned(
          right: -height * 0.15,
          top: -height * 0.15,
          child: Container(
            width: height * 0.7,
            height: height * 0.7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
        ),
        Center(
          child: Icon(cat.icon, color: Colors.white, size: height * 0.42),
        ),
      ],
    );
  }
}

String _compact(int n) =>
    n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}K' : n.toString();

class RatingRow extends StatelessWidget {
  final double rating;
  final int reviews;
  const RatingRow({super.key, required this.rating, required this.reviews});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, color: AppColors.star, size: 16),
        const SizedBox(width: 3),
        Text(
          rating.toStringAsFixed(1),
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
        ),
        const SizedBox(width: 4),
        Text(
          '(${_compact(reviews)})',
          style: TextStyle(fontSize: 11, color: context.subText),
        ),
      ],
    );
  }
}

class PriceRow extends StatelessWidget {
  final Course course;
  const PriceRow({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    final cur = context.tr('currency');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${course.price} $cur',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 14,
            color: AppColors.accent,
          ),
        ),
        if (course.oldPrice != null) ...[
          const SizedBox(width: 6),
          Text(
            '${course.oldPrice}',
            style: TextStyle(
              fontSize: 11,
              color: context.subText,
              decoration: TextDecoration.lineThrough,
            ),
          ),
        ],
      ],
    );
  }
}

/// بطاقة عمودية (للقوائم الأفقية)
class CourseCard extends StatelessWidget {
  final Course course;
  final double width;
  const CourseCard({super.key, required this.course, this.width = 210});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/course/${course.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CourseThumb(
              categoryId: course.categoryId,
              coverUrl: course.coverUrl,
              width: double.infinity,
              height: 110,
            ),
            const SizedBox(height: 10),
            Text(
              course.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              course.teacher,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: context.subText),
            ),
            const SizedBox(height: 6),
            RatingRow(rating: course.rating, reviews: course.reviews),
            const Spacer(),
            PriceRow(course: course),
          ],
        ),
      ),
    );
  }
}

/// بطاقة أفقية (للقوائم العمودية ونتائج البحث)
class CourseTile extends StatelessWidget {
  final Course course;
  const CourseTile({super.key, required this.course});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/course/${course.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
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
              width: 88,
              height: 88,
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
                    style: TextStyle(fontSize: 12, color: context.subText),
                  ),
                  const SizedBox(height: 6),
                  RatingRow(rating: course.rating, reviews: course.reviews),
                  const SizedBox(height: 4),
                  PriceRow(course: course),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}