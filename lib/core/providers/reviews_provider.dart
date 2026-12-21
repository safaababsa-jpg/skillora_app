import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_data.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/learning_repository.dart' show isServerId;
import '../repositories/reviews_repository.dart';
import 'settings_provider.dart';

class Review {
  final int stars; // 1..5
  final String comment;

  const Review({required this.stars, this.comment = ''});

  Map<String, dynamic> toJson() => {'s': stars, 'c': comment};

  static Review? tryParse(String? raw) {
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final s = (m['s'] as num).toInt();
      if (s < 1 || s > 5) return null;
      return Review(stars: s, comment: (m['c'] as String?) ?? '');
    } catch (_) {
      return null;
    }
  }
}

/// تقييم الطالب لكل دورة (courseId -> Review).
/// دورات السيرفر في Supabase، والتجريبية محلياً.
class ReviewsNotifier extends Notifier<Map<String, Review>> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);
  ReviewsRepository get _repo => ref.read(reviewsRepositoryProvider);

  @override
  Map<String, Review> build() {
    final remote = _repo.isRemote;
    final map = <String, Review>{};
    for (final c in courses) {
      if (remote && isServerId(c.id)) continue;
      final r = Review.tryParse(_prefs.getString('review_${c.id}'));
      if (r != null) map[c.id] = r;
    }
    if (remote) Future.microtask(refreshFromServer);
    return map;
  }

  /// تحميل تقييمات الطالب من السيرفر
  Future<void> refreshFromServer() async {
    final rows = await _repo.fetchMyReviews();
    if (rows == null) return;
    state = {
      for (final e in state.entries)
        if (!isServerId(e.key)) e.key: e.value,
      for (final e in rows.entries)
        e.key: Review(
          stars: (e.value['stars'] as num).toInt(),
          comment: (e.value['comment'] as String?) ?? '',
        ),
    };
  }

  /// يرجع false إذا فشل الحفظ في السيرفر
  Future<bool> submit(String courseId, int stars, String comment) async {
    final r = Review(stars: stars, comment: comment.trim());

    if (_repo.isRemote && isServerId(courseId)) {
      final ok = await _repo.submitReview(courseId, stars, r.comment);
      if (!ok) return false;
      state = {...state, courseId: r};
      // نحدّث الكتالوج ليظهر متوسط التقييم الجديد
      await CatalogRepository.loadCatalog();
      return true;
    }

    _prefs.setString('review_$courseId', jsonEncode(r.toJson()));
    state = {...state, courseId: r};
    return true;
  }
}

final reviewsProvider =
    NotifierProvider<ReviewsNotifier, Map<String, Review>>(ReviewsNotifier.new);