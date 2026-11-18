import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشة 8: الصفحة الرئيسية (طالب)
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bestSellers = [...courses]
      ..sort((a, b) => b.reviews.compareTo(a.reviews));
    final newest = courses.reversed.take(4).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            // الرأس
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.tr('hello'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  const LanguageButton(),
                  const ThemeButton(),
                ],
              ),
            ),
            // البحث
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: InkWell(
                onTap: () => context.push('/search'),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? AppColors.darkSurface
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, color: context.subText),
                      const SizedBox(width: 10),
                      Text(
                        context.tr('searchHint'),
                        style: TextStyle(color: context.subText),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const _Banner(),
            const SizedBox(height: 22),
            _SectionHeader(
              title: context.tr('categories'),
              onSeeAll: () => context.go('/categories'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 16),
                itemBuilder: (_, i) {
                  final cat = categories[i];
                  return InkWell(
                    onTap: () => context.push('/search?cat=${cat.id}'),
                    borderRadius: BorderRadius.circular(16),
                    child: SizedBox(
                      width: 72,
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: cat.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(cat.icon, color: cat.color, size: 28),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            context.tr(cat.nameKey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
            _SectionHeader(
              title: context.tr('bestSellers'),
              onSeeAll: () => context.push('/search'),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 270,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: 5,
                separatorBuilder: (_, _) => const SizedBox(width: 14),
                itemBuilder: (_, i) => CourseCard(course: bestSellers[i]),
              ),
            ),
            const SizedBox(height: 22),
            _SectionHeader(
              title: context.tr('newCourses'),
              onSeeAll: () => context.push('/search'),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (final c in newest) ...[
                    CourseTile(course: c),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback onSeeAll;
  const _SectionHeader({required this.title, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          TextButton(onPressed: onSeeAll, child: Text(context.tr('seeAll'))),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 158,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1E4FA3), Color(0xFF0A1A44)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                left: -30,
                bottom: -40,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.accent.withValues(alpha: 0.28),
                  ),
                ),
              ),
              Positioned(
                left: 14,
                top: 14,
                child: Icon(
                  Icons.auto_stories_rounded,
                  size: 96,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 190,
                      child: Text(
                        context.tr('bannerTitle'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: 130,
                      height: 40,
                      child: ElevatedButton(
                        onPressed: () => context.push('/search'),
                        child: Text(context.tr('discover')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}