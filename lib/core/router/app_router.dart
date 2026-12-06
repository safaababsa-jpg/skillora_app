import 'package:go_router/go_router.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/otp_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/course/course_details_screen.dart';
import '../../features/course/live_screen.dart';
import '../../features/course/pdf_viewer_screen.dart';
import '../../features/course/rate_course_screen.dart';
import '../../features/course/video_lesson_screen.dart';
import '../../features/home/categories_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/search_screen.dart';
import '../../features/learning/certificate_screen.dart';
import '../../features/learning/course_progress_screen.dart';
import '../../features/learning/my_courses_screen.dart';
import '../../features/onboarding/account_type_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/payment/checkout_screen.dart';
import '../../features/payment/payment_method_screen.dart';
import '../../features/payment/payment_success_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/shell/main_shell.dart';
import '../data/mock_data.dart';
import '../models/course.dart';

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
            builder: (_, __) => const MyCoursesScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, __) => const NotificationsScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/profile',
            builder: (_, __) => const ProfileScreen(),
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
    // تقييم الدورة (للمشترين فقط)
    GoRoute(
      path: '/rate/:id',
      builder: (_, state) =>
          RateCourseScreen(courseId: state.pathParameters['id'] ?? '1'),
    ),
    // الدفع
    GoRoute(
      path: '/checkout/:id',
      builder: (_, state) =>
          CheckoutScreen(courseId: state.pathParameters['id'] ?? '1'),
    ),
    GoRoute(
      path: '/payment-method/:id',
      builder: (_, state) =>
          PaymentMethodScreen(courseId: state.pathParameters['id'] ?? '1'),
    ),
    GoRoute(
      path: '/payment-success/:id',
      builder: (_, state) => PaymentSuccessScreen(
        courseId: state.pathParameters['id'] ?? '1',
        method: state.uri.queryParameters['m'] ?? 'cib',
      ),
    ),
    // التعلم
    GoRoute(
      path: '/progress/:id',
      builder: (_, state) =>
          CourseProgressScreen(courseId: state.pathParameters['id'] ?? '1'),
    ),
    GoRoute(
      path: '/certificate/:id',
      builder: (_, state) =>
          CertificateScreen(courseId: state.pathParameters['id'] ?? '1'),
    ),
  ],
);