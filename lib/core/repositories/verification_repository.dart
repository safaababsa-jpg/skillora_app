import 'dart:typed_data';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

const _bucket = 'verification-docs';

/// وثيقة اختارها الأستاذ قبل الإرسال
class PickedDoc {
  final Uint8List bytes;
  final String ext; // jpg | jpeg | png | webp | pdf
  final String name;
  const PickedDoc({required this.bytes, required this.ext, required this.name});
}

/// حالة طلب الأستاذ كما في السيرفر
class VerificationInfo {
  final String status; // none | pending | approved | flagged | rejected
  final String? rejectReason;
  const VerificationInfo(this.status, [this.rejectReason]);
}

/// طلب ينتظر قرار الإدارة
class PendingVerification {
  final String teacherId;
  final String name;
  final String email;
  final List<String> paths; // [شهادة، هوية، وثيقة مهنية]
  const PendingVerification({
    required this.teacherId,
    required this.name,
    required this.email,
    required this.paths,
  });
}

class VerificationRepository {
  static const maxDocBytes = 10 * 1024 * 1024;
  static const extensions = {'jpg', 'jpeg', 'png', 'webp', 'pdf'};

  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  /// يرجع null إذا تعذّر الاتصال
  Future<VerificationInfo?> fetchMine() async {
    if (!isRemote) return null;
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    try {
      final row = await _db
          .from('verification_requests')
          .select('status, reject_reason')
          .eq('teacher_id', uid)
          .maybeSingle();
      if (row == null) return const VerificationInfo('none');
      return VerificationInfo(
        row['status'] as String,
        row['reject_reason'] as String?,
      );
    } catch (_) {
      return null;
    }
  }

  /// يرفع الوثيقة إلى مجلد الأستاذ ويرجع مسارها، أو null
  Future<String?> uploadDoc(PickedDoc doc) async {
    if (!isRemote) return null;
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return null;
    final ext = doc.ext.toLowerCase();
    final type = switch (ext) {
      'pdf' => 'application/pdf',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
    try {
      final path = '$uid/${DateTime.now().microsecondsSinceEpoch}.$ext';
      await _db.storage.from(_bucket).uploadBinary(
            path,
            doc.bytes,
            fileOptions: FileOptions(contentType: type),
          );
      return path;
    } catch (_) {
      return null;
    }
  }

  Future<bool> submit(List<String> paths) async {
    if (!isRemote || paths.length != 3) return false;
    try {
      await _db.rpc('submit_verification', params: {
        'p_university': paths[0],
        'p_id': paths[1],
        'p_pro': paths[2],
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  // ---------- الإدارة ----------

  /// يرمي خطأ إذا لم يكن الحساب مديراً
  Future<List<PendingVerification>> fetchPending() async {
    final rows = await _db.rpc('admin_verifications') as List<dynamic>;
    return [
      for (final r in rows)
        PendingVerification(
          teacherId: r['teacher_id'] as String,
          name: (r['full_name'] as String?) ?? '',
          email: (r['email'] as String?) ?? '',
          paths: [
            r['doc_university'] as String,
            r['doc_id'] as String,
            r['doc_pro'] as String,
          ],
        ),
    ];
  }

  /// رابط مؤقت (5 دقائق) لفتح وثيقة
  Future<String?> docUrl(String path) async {
    try {
      return await _db.storage.from(_bucket).createSignedUrl(path, 300);
    } catch (_) {
      return null;
    }
  }

  Future<bool> review(
    String teacherId, {
    required bool approve,
    String? reason,
  }) async {
    try {
      await _db.rpc('review_verification', params: {
        'p_teacher': teacherId,
        'p_approve': approve,
        'p_reason': reason,
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}

final verificationRepositoryProvider =
    Provider<VerificationRepository>((ref) => VerificationRepository());

final pendingVerificationsProvider =
    FutureProvider.autoDispose<List<PendingVerification>>(
  (ref) => ref.read(verificationRepositoryProvider).fetchPending(),
);