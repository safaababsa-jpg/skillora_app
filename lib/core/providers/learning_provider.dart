import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_data.dart';
import '../repositories/learning_repository.dart';
import 'settings_provider.dart';

/// الدورات المشتراة وتقدم الطالب في كل دورة.
/// دورات السيرفر (UUID) تُحفظ في Supabase، والدورات التجريبية محلياً.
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
  LearningRepository get _repo => ref.read(learningRepositoryProvider);

  @override
  LearningState build() {
    // المحلي: كل شيء في الوضع التجريبي، والتجريبي فقط (غير UUID) مع Supabase
    final remote = _repo.isRemote;
    final saved = (_prefs.getStringList('purchased') ?? <String>[]).toSet();
    final purchased = <String>{
      for (final id in saved)
        if (!remote || !isServerId(id)) id,
    };
    final done = <String, Set<String>>{
      for (final id in purchased)
        id: (_prefs.getStringList('done_$id') ?? <String>[]).toSet(),
    };
    if (remote) Future.microtask(refreshFromServer);
    return LearningState(purchased: purchased, done: done);
  }

  /// تحميل مشتريات الطالب وتقدمه من السيرفر
  Future<void> refreshFromServer() async {
    final snap = await _repo.fetchLearning();
    if (snap == null) return;
    final localIds = state.purchased.where((id) => !isServerId(id)).toList();
    state = LearningState(
      purchased: {...localIds, ...snap.purchased},
      done: {
        for (final id in localIds) id: state.done[id] ?? <String>{},
        ...snap.done,
      },
    );
  }

  /// يُستدعى بعد نجاح الدفع. يرجع false إذا فشل تسجيل الشراء.
  Future<bool> purchase(String courseId, {String method = 'cib'}) async {
    if (state.isPurchased(courseId)) return true;

    if (_repo.isRemote && isServerId(courseId)) {
      final ok = await _repo.purchase(courseId, method);
      if (!ok) return false;
    } else {
      _prefs.setStringList('purchased', [...state.purchased, courseId]);
    }
    state = LearningState(
      purchased: {...state.purchased, courseId},
      done: {...state.done, courseId: state.done[courseId] ?? <String>{}},
    );
    return true;
  }

  /// يُسجَّل الدرس كمكتمل عند فتحه (للتجربة)
  void completeLesson(String courseId, String lessonId) {
    if (!state.isPurchased(courseId)) return;
    final current = state.done[courseId] ?? <String>{};
    if (current.contains(lessonId)) return;
    final updated = {...current, lessonId};

    if (_repo.isRemote && isServerId(courseId)) {
      unawaited(_repo.completeLesson(courseId, lessonId));
    } else {
      _prefs.setStringList('done_$courseId', updated.toList());
    }
    state = LearningState(
      purchased: state.purchased,
      done: {...state.done, courseId: updated},
    );
  }
}

final learningProvider =
    NotifierProvider<LearningNotifier, LearningState>(LearningNotifier.new);