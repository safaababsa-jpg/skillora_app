import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

final _uuidPattern =
    RegExp(r'^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$');

/// هل المعرّف لدورة/درس من السيرفر (UUID)؟ المعرّفات التجريبية مثل '1' و'l1' لا.
bool isServerId(String id) => _uuidPattern.hasMatch(id);

/// ما اشتراه الطالب وما أكمله (من السيرفر)
class LearningSnapshot {
  final Set<String> purchased;
  final Map<String, Set<String>> done; // courseId -> ids الدروس المكتملة

  const LearningSnapshot({required this.purchased, required this.done});
}

/// طبقة المشتريات وتقدم الطالب.
/// بدون Supabase، أو بدون جلسة دخول، ترجع null/false ويبقى التخزين المحلي.
class LearningRepository {
  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  String? get _uid => isRemote ? _db.auth.currentUser?.id : null;

  Future<LearningSnapshot?> fetchLearning() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final bought =
          await _db.from('purchases').select('course_id').eq('user_id', uid);
      final progress = await _db
          .from('lesson_progress')
          .select('course_id, lesson_id')
          .eq('user_id', uid);

      final purchased = <String>{for (final r in bought) r['course_id'] as String};
      final done = <String, Set<String>>{
        for (final id in purchased) id: <String>{},
      };
      for (final r in progress) {
        (done[r['course_id'] as String] ??= <String>{})
            .add(r['lesson_id'] as String);
      }
      return LearningSnapshot(purchased: purchased, done: done);
    } catch (_) {
      return null;
    }
  }

  Future<bool> purchase(String courseId, String method) async {
    if (_uid == null) return false;
    try {
      await _db.rpc(
        'purchase_course',
        params: {'p_course': courseId, 'p_method': method},
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> completeLesson(String courseId, String lessonId) async {
    final uid = _uid;
    if (uid == null) return false;
    try {
      await _db.from('lesson_progress').upsert(
        {'user_id': uid, 'lesson_id': lessonId, 'course_id': courseId},
        onConflict: 'user_id,lesson_id',
        ignoreDuplicates: true,
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

final learningRepositoryProvider =
    Provider<LearningRepository>((ref) => LearningRepository());