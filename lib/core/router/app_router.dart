import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/otp_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/course/course_details_screen.dart';
import '../../features/course/live_screen.dart';
import '../../features/course/pdf_viewer_screen.dart';
import '../../features/course/video_lesson_screen.dart';
import '../../features/home/categories_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/search_screen.dart';
import '../../features/onboarding/account_type_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/shell/main_shell.dart';
import '../data/mock_data.dart';
import '../l10n/app_strings.dart';
import '../models/course.dart';
import '../widgets/app_back_button.dart';
import '../widgets/settings_buttons.dart';

/// شاشة مؤقتة للأقسام اللي لسه ما بنيناهاش
class _Placeholder extends StatelessWidget {
  final String titleKey;
  final IconData icon;
  final bool showBack;
  const _Placeholder({
    required this.titleKey,
    required this.icon,
    this.showBack = false,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: showBack ? const AppBackButton() : null,
        automaticallyImplyLeading: showBack,
        title: Text(context.tr(titleKey)),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(context.tr('comingSoon')),
          ],
        ),
      ),
    );
  }
}

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
    GoRoute(path: '/onboarding', builder: (_, __) => const OnboardingScreen()),
    GoRoute(
      path: '/account-type',
      builder: (_, __) => const AccountTypeScreen(),
    ),
    GoRoute(
      path: '/register/:role',
      builder: (_, state) =>
          RegisterScreen(role: state.pathParameters['role'] ?? 'student'),
    ),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(path: '/otp', builder: (_, __) => const OtpScreen()),
    GoRoute(
      path: '/forgot-password',
      builder: (_, __) => const ForgotPasswordScreen(),
    ),

    // الهيكل الرئيسي مع شريط التنقل السفلي
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => MainShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/categories',
            builder: (_, __) => const CategoriesScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/my-courses',
            builder: (_, __) => const _Placeholder(
              titleKey: 'navMyCourses',
              icon: Icons.play_circle_rounded,
            ),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, __) => const _Placeholder(
              titleKey: 'navNotifications',
              icon: Icons.notifications_rounded,
            ),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/profile',
            builder: (_, __) => const _Placeholder(
              titleKey: 'navProfile',
              icon: Icons.person_rounded,
            ),
          ),
        ]),
      ],
    ),

    // شاشات خارج الشريط السفلي
    GoRoute(
      path: '/search',
      builder: (_, state) => SearchScreen(
        initialQuery: state.uri.queryParameters['q'],
        categoryId: state.uri.queryParameters['cat'],
      ),
    ),
    GoRoute(
      path: '/course/:id',
      builder: (_, state) =>
          CourseDetailsScreen(courseId: state.pathParameters['id'] ?? '1'),
    ),
    // الدرس: فيديو أو PDF أو بث مباشر حسب النوع
    GoRoute(
      path: '/lesson/:courseId/:lessonId',
      builder: (_, state) {
        final course = courseById(state.pathParameters['courseId'] ?? '1');
        final lesson = findLesson(state.pathParameters['lessonId'] ?? 'l1');
        switch (lesson.type) {
          case LessonType.video:
            return VideoLessonScreen(course: course, lesson: lesson);
          case LessonType.pdf:
            return PdfViewerScreen(course: course, lesson: lesson);
          case LessonType.live:
            return LiveScreen(course: course, lesson: lesson);
        }
      },
    ),
    // مؤقتاً - نبنيها في الخطوة 7 (الدفع)
    GoRoute(
      path: '/checkout/:id',
      builder: (_, __) => const _Placeholder(
        titleKey: 'subscribeNow',
        icon: Icons.payments_rounded,
        showBack: true,
      ),
    ),
  ],
);