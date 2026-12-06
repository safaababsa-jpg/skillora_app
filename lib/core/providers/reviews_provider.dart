import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_data.dart';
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

/// تقييم الطالب لكل دورة (courseId -> Review). يُحفظ محلياً الآن.
class ReviewsNotifier extends Notifier<Map<String, Review>> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  Map<String, Review> build() {
    final map = <String, Review>{};
    for (final c in courses) {
      final r = Review.tryParse(_prefs.getString('review_${c.id}'));
      if (r != null) map[c.id] = r;
    }
    return map;
  }

  void submit(String courseId, int stars, String comment) {
    final r = Review(stars: stars, comment: comment.trim());
    _prefs.setString('review_$courseId', jsonEncode(r.toJson()));
    state = {...state, courseId: r};
  }
}

final reviewsProvider =
    NotifierProvider<ReviewsNotifier, Map<String, Review>>(ReviewsNotifier.new);