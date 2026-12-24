import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/course.dart';

/// درس كما يراه الأستاذ في شاشة الإدارة
class ContentLesson {
  final String id;
  final String title;
  final LessonType type;
  final bool free;
  final int position;
  final String? filePath;

  const ContentLesson({
    required this.id,
    required this.title,
    required this.type,
    required this.free,
    required this.position,
    this.filePath,
  });
}

class ContentChapter {
  final String id;
  final String title;
  final int position;
  final List<ContentLesson> lessons;

  const ContentChapter({
    required this.id,
    required this.title,
    required this.position,
    required this.lessons,
  });
}

/// طبقة إدارة فصول ودروس الدورة (للأستاذ صاحب الدورة).
/// الصلاحيات من RLS، وسلامة البيانات من trigger في 010_lessons_guard.sql.
class ContentRepository {
  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  static List<Map<String, dynamic>> _sorted(dynamic raw) {
    final list = [
      for (final e in (raw as List? ?? const []))
        Map<String, dynamic>.from(e as Map),
    ];
    list.sort(
      (a, b) =>
          ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0),
    );
    return list;
  }

  Future<List<ContentChapter>?> fetchContent(String courseId) async {
    if (!isRemote) return null;
    try {
      final rows = await _db
          .from('chapters')
          .select(
            'id, title, position, '
            'lessons(id, title, type, is_free, position, file_path)',
          )
          .eq('course_id', courseId);
      return [
        for (final c in _sorted(rows))
          ContentChapter(
            id: c['id'] as String,
            title: c['title'] as String,
            position: (c['position'] as num?)?.toInt() ?? 0,
            lessons: [
              for (final l in _sorted(c['lessons']))
                ContentLesson(
                  id: l['id'] as String,
                  title: l['title'] as String,
                  type: LessonType.values.firstWhere(
                    (t) => t.name == l['type'],
                    orElse: () => LessonType.video,
                  ),
                  free: (l['is_free'] as bool?) ?? false,
                  position: (l['position'] as num?)?.toInt() ?? 0,
                  filePath: l['file_path'] as String?,
                ),
            ],
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  Future<bool> addChapter(String courseId, String title, int position) =>
      _try(() => _db.from('chapters').insert({
            'course_id': courseId,
            'title': title,
            'position': position,
          }));

  Future<bool> renameChapter(String id, String title) =>
      _try(() => _db.from('chapters').update({'title': title}).eq('id', id));

  /// حذف الفصل يحذف دروسه تلقائياً (cascade)
  Future<bool> deleteChapter(String id) =>
      _try(() => _db.from('chapters').delete().eq('id', id));

  Future<bool> addLesson({
    required String courseId,
    required String chapterId,
    required String title,
    required LessonType type,
    required bool free,
    required int position,
    String? filePath,
  }) =>
      _try(() => _db.from('lessons').insert({
            'course_id': courseId,
            'chapter_id': chapterId,
            'title': title,
            'type': type.name,
            'minutes': 10, // مدة افتراضية حتى قراءة المدة الحقيقية
            'is_free': free,
            'position': position,
            if (filePath != null) 'file_path': filePath,
          }));

  /// [filePath] يُرسل فقط عند استبدال الملف
  Future<bool> updateLesson({
    required String id,
    required String title,
    required bool free,
    String? filePath,
  }) =>
      _try(() => _db.from('lessons').update({
            'title': title,
            'is_free': free,
            if (filePath != null) 'file_path': filePath,
          }).eq('id', id));

  Future<bool> deleteLesson(String id) =>
      _try(() => _db.from('lessons').delete().eq('id', id));

  Future<bool> _try(Future<dynamic> Function() action) async {
    if (!isRemote) return false;
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    }
  }
}

final contentRepositoryProvider =
    Provider<ContentRepository>((ref) => ContentRepository());