import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../app_colors.dart';
import '../config/supabase_config.dart';
import '../data/mock_notifications.dart';
import '../data/mock_teacher.dart';

/// إشعارات المستخدم من Supabase
class NotificationsRepository {
  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  String? get _uid => isRemote ? _db.auth.currentUser?.id : null;

  /// يرجع null إذا لا توجد جلسة أو تعذّر الاتصال
  Future<List<AppNotification>?> fetch() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final rows = await _db
          .from('notifications')
          .select('id, type, data, read_at, created_at')
          .eq('user_id', uid)
          .order('created_at', ascending: false)
          .limit(50);
      return [
        for (final r in rows)
          if (_map(r) case final n?) n,
      ];
    } catch (_) {
      return null;
    }
  }

  /// بدون [id] تُعلَّم كل الإشعارات كمقروءة
  Future<void> markRead([String? id]) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      var query = _db
          .from('notifications')
          .update({'read_at': DateTime.now().toUtc().toIso8601String()})
          .eq('user_id', uid);
      if (id != null) query = query.eq('id', id);
      await query;
    } catch (_) {
      // تبقى غير مقروءة وتظهر من جديد عند التحديث القادم
    }
  }

  AppNotification? _map(Map<String, dynamic> r) {
    final type = r['type'] as String;
    final data = Map<String, dynamic>.from(r['data'] as Map);
    final courseId = data['course_id'] as String?;
    final amount = data['amount'] as num?;

    final (String key, IconData icon, Color color, String? route) =
        switch (type) {
      'new_lesson' => (
          'ntNewLesson',
          Icons.play_circle_rounded,
          AppColors.primaryLight,
          courseId == null ? null : '/course/$courseId',
        ),
      'new_live' => (
          'ntLive',
          Icons.live_tv_rounded,
          AppColors.accent,
          '/lives',
        ),
      'live_reminder' => (
          'ntLiveSoon',
          Icons.alarm_rounded,
          AppColors.accent,
          '/lives',
        ),
      'new_student' => (
          'ntSale',
          Icons.person_add_rounded,
          AppColors.success,
          '/teacher/students',
        ),
      'verification_approved' => (
          'ntVerifyOk',
          Icons.verified_rounded,
          AppColors.success,
          '/teacher/verify',
        ),
      'verification_rejected' => (
          'ntVerifyNo',
          Icons.gpp_bad_rounded,
          AppColors.error,
          '/teacher/verify',
        ),
      'payout_paid' => (
          'ntPaid',
          Icons.payments_rounded,
          AppColors.success,
          '/teacher/earnings',
        ),
      'payout_rejected' => (
          'ntPayNo',
          Icons.money_off_rounded,
          AppColors.error,
          '/teacher/earnings',
        ),
      _ => ('', Icons.notifications_rounded, AppColors.accent, null),
    };
    if (key.isEmpty) return null; // نوع لا يعرفه هذا الإصدار

    final created = DateTime.parse(r['created_at'] as String);
    final minutes = DateTime.now().difference(created).inMinutes;
    return AppNotification(
      id: r['id'] as String,
      titleKey: '${key}T',
      bodyKey: '${key}B',
      icon: icon,
      color: color,
      minutesAgo: minutes < 0 ? 0 : minutes,
      route: route,
      courseTitle: data['course'] as String?,
      amount: amount == null ? null : formatAmount(amount.toInt()),
      reasonKey: data['reason'] as String?,
      isRead: r['read_at'] != null,
    );
  }
}

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) => NotificationsRepository());