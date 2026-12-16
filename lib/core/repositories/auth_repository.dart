import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// نتيجة عملية مصادقة: نجاح (مع الدور إن وُجد) أو مفتاح ترجمة للخطأ.
class AuthResult {
  final bool ok;
  final String? errorKey;
  final String? role; // 'student' | 'teacher'

  const AuthResult.success({this.role})
      : ok = true,
        errorKey = null;
  const AuthResult.failure(this.errorKey)
      : ok = false,
        role = null;
}

/// طبقة المصادقة. بدون إعدادات Supabase تنجح كل العمليات (وضع تجريبي).
class AuthRepository {
  bool get isConfigured => SupabaseConfig.isConfigured;

  /// هل توجد جلسة محفوظة (تُستعمل في شاشة البداية)
  static bool get hasSession =>
      SupabaseConfig.isConfigured &&
      Supabase.instance.client.auth.currentSession != null;

  SupabaseClient get _db => Supabase.instance.client;

  String? get currentEmail => isConfigured ? _db.auth.currentUser?.email : null;

  String? get currentName {
    if (!isConfigured) return null;
    final name = _db.auth.currentUser?.userMetadata?['full_name'];
    return (name is String && name.trim().isNotEmpty) ? name : null;
  }

  Future<AuthResult> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? phone,
    String? specialization,
  }) async {
    if (!isConfigured) return const AuthResult.success();
    try {
      final res = await _db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'role': role,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
          if (specialization != null && specialization.trim().isNotEmpty)
            'specialization': specialization.trim(),
        },
      );
      // بريد مسجّل مسبقاً: Supabase يرجع مستخدماً بدون identities
      final user = res.user;
      if (user != null && (user.identities?.isEmpty ?? false)) {
        return const AuthResult.failure('errEmailTaken');
      }
      return const AuthResult.success();
    } on AuthException catch (e) {
      return AuthResult.failure(_keyFor(e));
    } catch (_) {
      return const AuthResult.failure('errNetwork');
    }
  }

  Future<AuthResult> signIn(String email, String password) async {
    if (!isConfigured) return const AuthResult.success();
    try {
      await _db.auth.signInWithPassword(email: email.trim(), password: password);
      return AuthResult.success(role: await _fetchRole());
    } on AuthException catch (e) {
      return AuthResult.failure(_keyFor(e));
    } catch (_) {
      return const AuthResult.failure('errNetwork');
    }
  }

  /// تأكيد الرمز: [recovery] = true لاستعادة كلمة المرور، وإلا لتأكيد التسجيل.
  Future<AuthResult> verifyCode({
    required String email,
    required String code,
    required bool recovery,
  }) async {
    if (!isConfigured) return const AuthResult.success();
    try {
      await _db.auth.verifyOTP(
        email: email.trim(),
        token: code,
        type: recovery ? OtpType.recovery : OtpType.signup,
      );
      return AuthResult.success(role: await _fetchRole());
    } on AuthException catch (e) {
      return AuthResult.failure(_keyFor(e));
    } catch (_) {
      return const AuthResult.failure('errNetwork');
    }
  }

  Future<AuthResult> resendCode(String email, {required bool recovery}) async {
    if (!isConfigured) return const AuthResult.success();
    try {
      if (recovery) {
        await _db.auth.resetPasswordForEmail(email.trim());
      } else {
        await _db.auth.resend(type: OtpType.signup, email: email.trim());
      }
      return const AuthResult.success();
    } on AuthException catch (e) {
      return AuthResult.failure(_keyFor(e));
    } catch (_) {
      return const AuthResult.failure('errNetwork');
    }
  }

  Future<AuthResult> sendResetCode(String email) =>
      resendCode(email, recovery: true);

  Future<AuthResult> updatePassword(String newPassword) async {
    if (!isConfigured) return const AuthResult.success();
    try {
      await _db.auth.updateUser(UserAttributes(password: newPassword));
      return const AuthResult.success();
    } on AuthException catch (e) {
      return AuthResult.failure(_keyFor(e));
    } catch (_) {
      return const AuthResult.failure('errNetwork');
    }
  }

  Future<void> signOut() async {
    if (!isConfigured) return;
    try {
      await _db.auth.signOut();
    } catch (_) {
      // نتجاهل: الخروج المحلي يكفي
    }
  }

  Future<String?> _fetchRole() async {
    try {
      final uid = _db.auth.currentUser?.id;
      if (uid == null) return null;
      final row =
          await _db.from('profiles').select('role').eq('id', uid).maybeSingle();
      final role = row?['role'];
      return role is String ? role : null;
    } catch (_) {
      return null;
    }
  }

  /// تحويل خطأ Supabase إلى مفتاح ترجمة
  String _keyFor(AuthException e) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'errInvalidLogin';
    if (m.contains('already registered') || m.contains('already been registered')) {
      return 'errEmailTaken';
    }
    if (m.contains('not confirmed')) return 'errNotConfirmed';
    if (m.contains('rate limit') ||
        m.contains('security purposes') ||
        m.contains('too many')) {
      return 'errTooMany';
    }
    if (m.contains('token') || m.contains('otp') || m.contains('expired')) {
      return 'errInvalidCode';
    }
    return 'errGeneric';
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository());