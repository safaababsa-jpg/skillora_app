import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_data.dart';
import 'settings_provider.dart';

/// الدورات المشتراة وتقدم الطالب في كل دورة.
/// تُحفظ محلياً الآن، وتنتقل للسيرفر عند الربط.
class LearningState {
  final Set<String> purchased;
  final Map<String, Set<String>> done; // courseId -> ids الدروس المكتملة

  const LearningState({this.purchased = const {}, this.done = const {}});

  bool isPurchased(String courseId) => purchased.contains(courseId);

  int doneCount(String courseId) => done[courseId]?.length ?? 0;

  bool isDone(String courseId, String lessonId) =>
      done[courseId]?.contains(lessonId) ?? false;

  double progress(String courseId) {
    final total = totalLessons(courseId);
    if (total == 0) return 0;
    return (doneCount(courseId) / total).clamp(0.0, 1.0);
  }

  bool isCompleted(String courseId) => progress(courseId) >= 1;
}

class LearningNotifier extends Notifier<LearningState> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  LearningState build() {
    final purchased = (_prefs.getStringList('purchased') ?? <String>[]).toSet();
    final done = <String, Set<String>>{
      for (final id in purchased)
        id: (_prefs.getStringList('done_$id') ?? <String>[]).toSet(),
    };
    return LearningState(purchased: purchased, done: done);
  }

  /// يُستدعى بعد نجاح الدفع
  void purchase(String courseId) {
    if (state.isPurchased(courseId)) return;
    _prefs.setStringList('purchased', [...state.purchased, courseId]);
    state = LearningState(
      purchased: {...state.purchased, courseId},
      done: {...state.done, courseId: state.done[courseId] ?? <String>{}},
    );
  }

  /// يُسجَّل الدرس كمكتمل عند فتحه (للتجربة)
  void completeLesson(String courseId, String lessonId) {
    if (!state.isPurchased(courseId)) return;
    final current = state.done[courseId] ?? <String>{};
    if (current.contains(lessonId)) return;
    final updated = {...current, lessonId};
    _prefs.setStringList('done_$courseId', updated.toList());
    state = LearningState(
      purchased: state.purchased,
      done: {...state.done, courseId: updated},
    );
  }
}

final learningProvider =
    NotifierProvider<LearningNotifier, LearningState>(LearningNotifier.new);