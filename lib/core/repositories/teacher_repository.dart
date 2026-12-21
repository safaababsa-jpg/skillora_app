import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../data/mock_teacher.dart';

/// ملخص مبيعات الأستاذ (من السيرفر)
class TeacherDashboard {
  final int totalGross; // إجمالي المبيعات قبل اقتطاع نسبة المنصة
  final int students; // عدد الطلاب المختلفين
  final List<int> daily; // مبيعات آخر 30 يوماً (الأقدم أولاً)

  const TeacherDashboard({
    required this.totalGross,
    required this.students,
    required this.daily,
  });
}

/// طبقة بيانات لوحة الأستاذ. بدون Supabase أو جلسة ترجع null.
class TeacherRepository {
  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  bool get _ready => isRemote && _db.auth.currentUser != null;

  Future<TeacherDashboard?> fetchDashboard() async {
    if (!_ready) return null;
    try {
      final res = await _db.rpc('teacher_dashboard');
      final m = Map<String, dynamic>.from(res as Map);
      return TeacherDashboard(
        totalGross: (m['total_gross'] as num).toInt(),
        students: (m['students'] as num).toInt(),
        daily: [for (final v in (m['daily'] as List)) (v as num).toInt()],
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<StudentRow>?> fetchStudents() async {
    if (!_ready) return null;
    try {
      final rows = await _db.rpc('teacher_students') as List;
      final now = DateTime.now();
      return [
        for (final r in rows)
          StudentRow(
            r['student_name'] as String,
            r['course_id'] as String,
            (r['progress'] as num).toInt(),
            now.difference(DateTime.parse(r['purchased_at'] as String)).inDays,
            courseTitle: r['course_title'] as String,
          ),
      ];
    } catch (_) {
      return null;
    }
  }
}

final teacherRepositoryProvider =
    Provider<TeacherRepository>((ref) => TeacherRepository());