import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// رفع الملفات إلى Supabase Storage وجلب روابطها.
/// بدون Supabase أو جلسة دخول ترجع null.
class StorageRepository {
  /// الحد الأقصى لحجم صورة الغلاف (5 ميغا)
  static const maxCoverBytes = 5 * 1024 * 1024;

  /// الحد الأقصى لحجم ملف PDF (50 ميغا)
  static const maxPdfBytes = 50 * 1024 * 1024;

  /// الحد الأقصى لحجم الفيديو (50 ميغا = حد الخطة المجانية).
  /// عند الترقية لـ Pro ارفعيه هنا وفي مخزن lesson-videos (انظري 009_lesson_videos.sql)
  static const maxVideoBytes = 50 * 1024 * 1024;

  /// الامتدادات المسموحة للفيديو
  static const videoExtensions = {'mp4', 'webm'};

  /// الامتدادات المسموحة للغلاف
  static const coverExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  static String contentTypeFor(String ext) {
    switch (ext.toLowerCase()) {
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      default:
        return 'image/jpeg';
    }
  }

  /// يرفع الغلاف إلى مجلد الأستاذ ويرجع الرابط العام، أو null عند الفشل
  Future<String?> uploadCover({
    required Uint8List bytes,
    required String ext,
  }) async {
    if (!isRemote) return null;
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    try {
      final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _db.storage.from('covers').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: contentTypeFor(ext)),
          );
      return _db.storage.from('covers').getPublicUrl(path);
    } catch (_) {
      return null;
    }
  }

  /// يحذف غلافاً قديماً من رابطه العام (محاولة فقط، يتجاهل الفشل)
  Future<void> deleteCoverByUrl(String url) async {
    if (!isRemote) return;
    const marker = '/covers/';
    final i = url.indexOf(marker);
    if (i < 0) return;
    final path = url.substring(i + marker.length).split('?').first;
    if (path.isEmpty) return;
    try {
      await _db.storage.from('covers').remove([path]);
    } catch (_) {
      // لا يهم
    }
  }

  /// يحذف ملف درس من المخزن الخاص (محاولة فقط، يتجاهل الفشل)
  Future<void> deleteLessonFile(String path, {required bool video}) async {
    if (!isRemote) return;
    try {
      await _db.storage
          .from(video ? 'lesson-videos' : 'lesson-files')
          .remove([path]);
    } catch (_) {
      // لا يهم
    }
  }

  /// يرفع PDF إلى المخزن الخاص ويرجع مساره (وليس رابطاً عاماً)، أو null
  Future<String?> uploadLessonPdf({required Uint8List bytes}) async {
    if (!isRemote) return null;
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    try {
      final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.pdf';
      await _db.storage.from('lesson-files').uploadBinary(
            path,
            bytes,
            fileOptions: const FileOptions(contentType: 'application/pdf'),
          );
      return path;
    } catch (_) {
      return null;
    }
  }

  /// يرفع الفيديو إلى المخزن الخاص ويرجع مساره، أو null عند الفشل
  Future<String?> uploadLessonVideo({
    required Uint8List bytes,
    required String ext,
  }) async {
    if (!isRemote) return null;
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final e = videoExtensions.contains(ext.toLowerCase()) ? ext.toLowerCase() : 'mp4';
    try {
      final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.$e';
      await _db.storage.from('lesson-videos').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(
              contentType: e == 'webm' ? 'video/webm' : 'video/mp4',
            ),
          );
      return path;
    } catch (_) {
      return null;
    }
  }

  /// رابط مؤقت لملف خاص. يمنحه السيرفر فقط لمن اشترى الدورة أو لدرس مجاني.
  /// [bucket]: lesson-files (PDF) أو lesson-videos (فيديو)
  Future<String?> signedLessonUrl(
    String path, {
    int seconds = 600,
    String bucket = 'lesson-files',
  }) async {
    if (!isRemote) return null;
    try {
      return await _db.storage.from(bucket).createSignedUrl(path, seconds);
    } catch (_) {
      return null;
    }
  }
}

final storageRepositoryProvider =
    Provider<StorageRepository>((ref) => StorageRepository());