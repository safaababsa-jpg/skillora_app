import 'package:go_router/go_router.dart';
import '../../features/admin/admin_screen.dart';
import '../../features/auth/forgot_password_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/new_password_screen.dart';
import '../../features/auth/otp_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/course/course_details_screen.dart';
import '../../features/course/live_screen.dart';
import '../../features/course/live_sessions_screen.dart';
import '../config/supabase_config.dart';
import '../repositories/learning_repository.dart';
import '../../features/course/pdf_viewer_screen.dart';
import '../../features/course/rate_course_screen.dart';
import '../../features/course/video_lesson_screen.dart';
import '../../features/home/categories_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/home/search_screen.dart';
import '../../features/learning/certificate_screen.dart';
import '../../features/learning/verify_certificate_screen.dart';
import '../../features/learning/course_progress_screen.dart';
import '../../features/learning/my_courses_screen.dart';
import '../../features/onboarding/account_type_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/splash_screen.dart';
import '../../features/payment/checkout_screen.dart';
import '../../features/payment/payment_method_screen.dart';
import '../../features/payment/payments_list.dart';
import '../../features/payment/payment_success_screen.dart';
import '../../features/profile/account_settings_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/shell/main_shell.dart';
import '../../features/teacher/create_course_screen.dart';
import '../../features/teacher/earnings_screen.dart';
import '../../features/teacher/edit_course_screen.dart';
import '../../features/teacher/manage_content_screen.dart';
import '../../features/teacher/students_screen.dart';
import '../../features/teacher/teacher_courses_screen.dart';
import '../../features/teacher/teacher_home_screen.dart';
import '../../features/teacher/teacher_shell.dart';
import '../../features/teacher/verification_screen.dart';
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
    GoRoute(
      path: '/otp',
      builder: (_, state) => OtpScreen(
        email: state.uri.queryParameters['email'] ?? '',
        recovery: state.uri.queryParameters['mode'] == 'recovery',
      ),
    ),
    GoRoute(
      path: '/new-password',
      builder: (_, __) => const NewPasswordScreen(),
    ),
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

    // هيكل الأستاذ مع شريطه السفلي الخاص
    StatefulShellRoute.indexedStack(
      builder: (_, __, shell) => TeacherShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/teacher',
            builder: (_, __) => const TeacherHomeScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/teacher/courses',
            builder: (_, __) => const TeacherCoursesScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/teacher/students',
            builder: (_, __) => const StudentsScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/teacher/earnings',
            builder: (_, __) => const EarningsScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/teacher/profile',
            builder: (_, __) => const ProfileScreen(),
          ),
        ]),
      ],
    ),
    GoRoute(
      path: '/teacher/notifications',
      builder: (_, __) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/teacher/verify',
      builder: (_, __) => const VerificationScreen(),
    ),
    GoRoute(path: '/payments', builder: (_, __) => const MyPaymentsScreen()),
    GoRoute(
      path: '/verify',
      builder: (_, __) => const VerifyCertificateScreen(),
    ),
    GoRoute(
      path: '/verify/:code',
      builder: (_, state) =>
          VerifyCertificateScreen(code: state.pathParameters['code']),
    ),
    GoRoute(path: '/lives', builder: (_, __) => const LiveSessionsScreen()),
    GoRoute(
      path: '/account',
      builder: (_, __) => const AccountSettingsScreen(),
    ),
    GoRoute(path: '/admin', builder: (_, __) => const AdminScreen()),
    GoRoute(
      path: '/teacher/create',
      builder: (_, __) => const CreateCourseScreen(),
    ),
    GoRoute(
      path: '/teacher/content/:id',
      builder: (_, state) =>
          ManageContentScreen(courseId: state.pathParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/teacher/edit/:id',
      builder: (_, state) =>
          EditCourseScreen(courseId: state.pathParameters['id'] ?? ''),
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
            // الدورة الحقيقية: قائمة الحصص المبرمجة
            return SupabaseConfig.isConfigured && isServerId(course.id)
                ? LiveSessionsScreen(courseId: course.id)
                : LiveScreen(course: course, lesson: lesson);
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