import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../data/mock_data.dart';
import '../data/mock_teacher.dart';
import '../models/course.dart';

/// بيانات دورة لشاشة التعديل
class CourseEditData {
  final String id;
  final String title;
  final String description;
  final String categoryId;
  final int price;
  final String? coverUrl;

  const CourseEditData({
    required this.id,
    required this.title,
    required this.description,
    required this.categoryId,
    required this.price,
    this.coverUrl,
  });
}

/// طبقة الكتالوج: الدورات والفصول والدروس من Supabase.
/// بدون إعدادات Supabase (أو إذا فشل الاتصال) يبقى الكتالوج التجريبي.
class CatalogRepository {
  bool get isConfigured => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  static const _courseFields =
      'id, title, teacher_name, category_id, price, old_price, hours, '
      'rating, reviews_count, cover_url, ';
  static const _chaptersTree = 'chapters(id, title, position, '
      'lessons(id, title, type, minutes, is_free, position, file_path))';

  static Course _courseFrom(Map<String, dynamic> r) => Course(
        id: r['id'] as String,
        title: r['title'] as String,
        teacher: (r['teacher_name'] as String?) ?? '',
        categoryId: r['category_id'] as String,
        rating: (r['rating'] as num?)?.toDouble() ?? 0,
        reviews: (r['reviews_count'] as num?)?.toInt() ?? 0,
        price: (r['price'] as num).toInt(),
        oldPrice: (r['old_price'] as num?)?.toInt(),
        hours: (r['hours'] as num?)?.toInt() ?? 0,
        coverUrl: r['cover_url'] as String?,
      );

  /// تحميل الدورات المنشورة مع فصولها ودروسها (يُستدعى عند بدء التطبيق).
  /// وللمستخدم المسجّل: دورات اشتراها ثم أُلغي نشرها، فتبقى متاحة له.
  /// إذا كانت قاعدة البيانات فارغة يبقى الكتالوج التجريبي للعرض.
  static Future<void> loadCatalog() async {
    if (!SupabaseConfig.isConfigured) return;
    try {
      final client = Supabase.instance.client;
      final rows = await client
          .from('courses')
          .select('$_courseFields$_chaptersTree')
          .eq('published', true)
          .order('created_at', ascending: false)
          .timeout(const Duration(seconds: 8));

      final list = <Course>[];
      final chaptersByCourse = <String, List<Chapter>>{};
      for (final r in rows) {
        list.add(_courseFrom(r));
        chaptersByCourse[r['id'] as String] = _parseChapters(r['chapters']);
      }
      if (list.isEmpty) return;

      final owned = <Course>[];
      final ownedChapters = <String, List<Chapter>>{};
      final uid = client.auth.currentUser?.id;
      if (uid != null) {
        try {
          final bought = await client
              .from('purchases')
              .select('courses($_courseFields published, $_chaptersTree)')
              .eq('user_id', uid)
              .timeout(const Duration(seconds: 8));
          for (final b in bought) {
            final c = b['courses'];
            if (c is! Map) continue;
            final m = Map<String, dynamic>.from(c);
            if (m['published'] == true) continue; // موجودة في الكتالوج أصلاً
            owned.add(_courseFrom(m));
            ownedChapters[m['id'] as String] = _parseChapters(m['chapters']);
          }
        } catch (_) {
          // لا يؤثر على الكتالوج الأساسي
        }
      }

      setCatalog(
        list,
        chaptersByCourse,
        owned: owned,
        ownedChapters: ownedChapters,
      );
    } catch (_) {
      // نبقي الكتالوج الحالي (تجريبي)
    }
  }

  static List<Map<String, dynamic>> _sorted(dynamic raw) {
    final list = [
      for (final e in (raw as List? ?? const [])) Map<String, dynamic>.from(e as Map),
    ];
    list.sort(
      (a, b) => ((a['position'] as num?) ?? 0).compareTo((b['position'] as num?) ?? 0),
    );
    return list;
  }

  static List<Chapter> _parseChapters(dynamic raw) {
    return [
      for (final c in _sorted(raw))
        Chapter(
          title: c['title'] as String,
          lessons: [
            for (final l in _sorted(c['lessons']))
              Lesson(
                id: l['id'] as String,
                title: l['title'] as String,
                type: LessonType.values.firstWhere(
                  (t) => t.name == l['type'],
                  orElse: () => LessonType.video,
                ),
                minutes: (l['minutes'] as num?)?.toInt() ?? 0,
                free: (l['is_free'] as bool?) ?? false,
                filePath: l['file_path'] as String?,
              ),
          ],
        ),
    ];
  }

  /// دورات الأستاذ الحالي (منشورة ومسودات). null = تعذّر التحميل.
  Future<List<TeacherCourse>?> fetchMyCourses() async {
    if (!isConfigured) return null;
    try {
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return null;
      final rows = await _db
          .from('courses')
          .select(
            'id, title, category_id, price, students_count, published, cover_url',
          )
          .eq('teacher_id', uid)
          .order('created_at', ascending: false);
      return [
        for (final r in rows)
          TeacherCourse(
            id: r['id'] as String,
            title: r['title'] as String,
            categoryId: r['category_id'] as String,
            price: (r['price'] as num).toInt(),
            students: (r['students_count'] as num?)?.toInt() ?? 0,
            published: r['published'] as bool,
            coverUrl: r['cover_url'] as String?,
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  /// إنشاء دورة بفصولها ودروسها في عملية واحدة (دالة create_course في SQL)
  Future<bool> createCourse({
    required String title,
    required String description,
    required String categoryId,
    required int price,
    required int hours,
    required bool publish,
    required List<Map<String, dynamic>> chapters,
    String? coverUrl,
  }) async {
    if (!isConfigured) return false;
    try {
      await _db.rpc(
        'create_course',
        params: {
          'p': {
            'title': title,
            'description': description,
            'category_id': categoryId,
            'price': price,
            'hours': hours,
            'published': publish,
            'cover_url': coverUrl,
            'chapters': chapters,
          },
        },
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  /// بيانات دورة الأستاذ للتعديل (RLS: دوراته فقط). null = غير موجودة.
  Future<CourseEditData?> fetchForEdit(String id) async {
    if (!isConfigured) return null;
    try {
      final r = await _db
          .from('courses')
          .select('id, title, description, category_id, price, cover_url')
          .eq('id', id)
          .eq('teacher_id', _db.auth.currentUser?.id ?? '')
          .maybeSingle();
      if (r == null) return null;
      return CourseEditData(
        id: r['id'] as String,
        title: r['title'] as String,
        description: (r['description'] as String?) ?? '',
        categoryId: r['category_id'] as String,
        price: (r['price'] as num).toInt(),
        coverUrl: r['cover_url'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// تعديل بيانات الدورة. [coverUrl] يُرسل فقط إذا تغيّر الغلاف.
  Future<bool> updateCourse({
    required String id,
    required String title,
    required String description,
    required String categoryId,
    required int price,
    String? coverUrl,
  }) async {
    if (!isConfigured) return false;
    try {
      await _db.from('courses').update({
        'title': title,
        'description': description,
        'category_id': categoryId,
        'price': price,
        if (coverUrl != null) 'cover_url': coverUrl,
      }).eq('id', id);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// هل للدورة مشتركون؟ null = تعذّر التحقق
  Future<bool?> hasBuyers(String courseId) async {
    if (!isConfigured) return null;
    try {
      final rows = await _db
          .from('purchases')
          .select('id')
          .eq('course_id', courseId)
          .limit(1);
      return rows.isNotEmpty;
    } catch (_) {
      return null;
    }
  }

  /// حذف الدورة نهائياً (فصولها ودروسها تُحذف تلقائياً).
  /// السيرفر يرفض إن كان لها مشتركون.
  Future<bool> deleteCourse(String courseId) async {
    if (!isConfigured) return false;
    try {
      await _db.from('courses').delete().eq('id', courseId);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> setPublished(String courseId, bool value) async {
    if (!isConfigured) return false;
    try {
      await _db.from('courses').update({'published': value}).eq('id', courseId);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final catalogRepositoryProvider =
    Provider<CatalogRepository>((ref) => CatalogRepository());