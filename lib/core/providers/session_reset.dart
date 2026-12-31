import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'earnings_provider.dart';
import 'learning_provider.dart';
import 'notifications_provider.dart';
import 'reviews_provider.dart';
import 'teacher_provider.dart';
import 'teacher_stats_provider.dart';
import 'verification_provider.dart';

/// يُستدعى عند الدخول والخروج: يمسح بيانات المستخدم المحفوظة في الذاكرة
/// حتى لا تظهر بيانات حساب سابق، ثم تُحمَّل من جديد عند الحاجة.
void resetUserData(WidgetRef ref) {
  ref.invalidate(learningProvider);
  ref.invalidate(reviewsProvider);
  ref.invalidate(teacherCoursesProvider);
  ref.invalidate(teacherStatsProvider);
  ref.invalidate(earningsProvider);
  ref.invalidate(verificationProvider);
  ref.invalidate(notificationsProvider);
  ref.invalidate(readNotificationsProvider);
}