import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/supabase_config.dart';
import '../data/mock_data.dart';
import '../data/mock_teacher.dart';
import '../repositories/catalog_repository.dart';
import 'settings_provider.dart';

/// دورات الأستاذ (منشورة أو مسودة) - تُحفظ محلياً الآن.
class TeacherCoursesNotifier extends Notifier<List<TeacherCourse>> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  List<TeacherCourse> build() {
    // الوضع الحقيقي: القائمة تأتي من Supabase
    if (SupabaseConfig.isConfigured) {
      Future.microtask(refreshFromServer);
      return const [];
    }
    final raw = _prefs.getString('t_courses');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List)
            .map((e) => TeacherCourse.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    const seedStudents = [1240, 860, 430];
    final seed = courses.take(3).toList();
    return List.generate(
      seed.length,
      (i) => TeacherCourse(
        id: seed[i].id,
        title: seed[i].title,
        categoryId: seed[i].categoryId,
        price: seed[i].price,
        students: seedStudents[i],
        published: true,
      ),
    );
  }

  void _save(List<TeacherCourse> value) {
    _prefs.setString(
      't_courses',
      jsonEncode(value.map((c) => c.toJson()).toList()),
    );
    state = value;
  }

  void add(TeacherCourse course) => _save([course, ...state]);

  /// حذف دورة محلياً (الوضع التجريبي)
  void removeLocal(String id) => _save([
        for (final c in state)
          if (c.id != id) c,
      ]);

  /// تعديل دورة محلياً (الوضع التجريبي)
  void updateLocal(
    String id, {
    required String title,
    required String categoryId,
    required int price,
  }) =>
      _save([
        for (final c in state)
          if (c.id == id)
            c.copyWith(title: title, categoryId: categoryId, price: price)
          else
            c,
      ]);

  /// تحميل دورات الأستاذ من السيرفر
  Future<void> refreshFromServer() async {
    final list = await ref.read(catalogRepositoryProvider).fetchMyCourses();
    if (list != null) state = list;
  }

  /// نشر / إلغاء نشر دورة. يرجع false إذا فشلت العملية.
  Future<bool> togglePublished(String id) async {
    final index = state.indexWhere((c) => c.id == id);
    if (index < 0) return false;
    final next = !state[index].published;

    if (SupabaseConfig.isConfigured) {
      final ok = await ref.read(catalogRepositoryProvider).setPublished(id, next);
      if (!ok) return false;
      state = [
        for (final c in state)
          if (c.id == id) c.copyWith(published: next) else c,
      ];
      return true;
    }
    _save([
      for (final c in state)
        if (c.id == id) c.copyWith(published: next) else c,
    ]);
    return true;
  }
}

final teacherCoursesProvider =
    NotifierProvider<TeacherCoursesNotifier, List<TeacherCourse>>(
  TeacherCoursesNotifier.new,
);

/// طلبات السحب (سجل المدفوعات)
class PayoutsNotifier extends Notifier<List<Payout>> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  List<Payout> build() {
    final raw = _prefs.getString('t_payouts');
    if (raw != null) {
      try {
        return (jsonDecode(raw) as List)
            .map((e) => Payout.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    final now = DateTime.now();
    int ago(int days) => now.subtract(Duration(days: days)).millisecondsSinceEpoch;
    return [
      Payout(id: 'p3', amount: 20000, createdMs: ago(12), paid: true),
      Payout(id: 'p2', amount: 40000, createdMs: ago(30), paid: true),
      Payout(id: 'p1', amount: 60000, createdMs: ago(45), paid: true),
    ];
  }

  void request(int amount) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final value = [
      Payout(id: 'p$now', amount: amount, createdMs: now, paid: false),
      ...state,
    ];
    _prefs.setString(
      't_payouts',
      jsonEncode(value.map((p) => p.toJson()).toList()),
    );
    state = value;
  }
}

final payoutsProvider =
    NotifierProvider<PayoutsNotifier, List<Payout>>(PayoutsNotifier.new);

/// الرصيد المتاح = حصة الأستاذ - كل ما سُحب أو طُلب سحبه
final availableBalanceProvider = Provider<int>((ref) {
  final payouts = ref.watch(payoutsProvider);
  return teacherNetTotal - payouts.fold<int>(0, (a, p) => a + p.amount);
});