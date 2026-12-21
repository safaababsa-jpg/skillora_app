import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/mock_teacher.dart';
import '../repositories/teacher_repository.dart';

/// إحصائيات لوحة الأستاذ: المبيعات والمنحنى وقائمة الطلاب.
class TeacherStats {
  final int totalGross;
  final int students;
  final List<int> daily;
  final List<StudentRow> rows;

  const TeacherStats({
    this.totalGross = 0,
    this.students = 0,
    this.daily = const [],
    this.rows = const [],
  });

  /// أرباح آخر 30 يوماً بعد اقتطاع نسبة المنصة
  int get net30 =>
      daily.fold<int>(0, (a, b) => a + b) * (100 - platformSharePercent) ~/ 100;
}

class TeacherStatsNotifier extends Notifier<TeacherStats> {
  @override
  TeacherStats build() {
    final repo = ref.read(teacherRepositoryProvider);
    if (repo.isRemote) {
      Future.microtask(refreshFromServer);
      return TeacherStats(daily: List<int>.filled(30, 0));
    }
    // الوضع التجريبي
    return const TeacherStats(
      totalGross: totalGrossSales,
      daily: earningsLast30,
      rows: mockStudents,
    );
  }

  /// تحديث الأرقام من السيرفر (يُستدعى أيضاً بالسحب للتحديث)
  Future<void> refreshFromServer() async {
    final repo = ref.read(teacherRepositoryProvider);
    final dashboard = await repo.fetchDashboard();
    final rows = await repo.fetchStudents();
    if (dashboard == null && rows == null) return;
    state = TeacherStats(
      totalGross: dashboard?.totalGross ?? state.totalGross,
      students: dashboard?.students ?? state.students,
      daily: dashboard?.daily ?? state.daily,
      rows: rows ?? state.rows,
    );
  }
}

final teacherStatsProvider =
    NotifierProvider<TeacherStatsNotifier, TeacherStats>(TeacherStatsNotifier.new);