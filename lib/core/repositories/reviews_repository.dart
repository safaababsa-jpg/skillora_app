import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// طبقة التقييمات. بدون Supabase أو بدون جلسة دخول ترجع null/false.
class ReviewsRepository {
  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  String? get _uid => isRemote ? _db.auth.currentUser?.id : null;

  /// تقييمات الطالب: courseId -> {stars, comment}
  Future<Map<String, Map<String, dynamic>>?> fetchMyReviews() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final rows = await _db
          .from('reviews')
          .select('course_id, stars, comment')
          .eq('user_id', uid);
      return {
        for (final r in rows)
          r['course_id'] as String: {
            'stars': (r['stars'] as num).toInt(),
            'comment': (r['comment'] as String?) ?? '',
          },
      };
    } catch (_) {
      return null;
    }
  }

  /// إرسال أو تعديل التقييم (للمشتري فقط، تتحقق الدالة في السيرفر)
  Future<bool> submitReview(String courseId, int stars, String comment) async {
    if (_uid == null) return false;
    try {
      await _db.rpc(
        'submit_review',
        params: {'p_course': courseId, 'p_stars': stars, 'p_comment': comment},
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

final reviewsRepositoryProvider =
    Provider<ReviewsRepository>((ref) => ReviewsRepository());