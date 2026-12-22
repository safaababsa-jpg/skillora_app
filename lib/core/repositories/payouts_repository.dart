import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../data/mock_teacher.dart';

/// أرقام الأرباح كما يحسبها السيرفر
class PayoutBalance {
  final int gross; // إجمالي المبيعات
  final int share; // حصة الأستاذ بعد اقتطاع المنصة
  final int available; // المتاح للسحب
  final int platformPercent;
  final int minPayout;

  const PayoutBalance({
    required this.gross,
    required this.share,
    required this.available,
    required this.platformPercent,
    required this.minPayout,
  });
}

/// طبقة الأرباح وطلبات السحب. بدون Supabase أو جلسة ترجع null/false.
class PayoutsRepository {
  bool get isRemote => SupabaseConfig.isConfigured;

  SupabaseClient get _db => Supabase.instance.client;

  String? get _uid => isRemote ? _db.auth.currentUser?.id : null;

  Future<PayoutBalance?> fetchBalance() async {
    if (_uid == null) return null;
    try {
      final res = await _db.rpc('teacher_balance');
      final m = Map<String, dynamic>.from(res as Map);
      return PayoutBalance(
        gross: (m['gross'] as num).toInt(),
        share: (m['share'] as num).toInt(),
        available: (m['available'] as num).toInt(),
        platformPercent: (m['platform_percent'] as num).toInt(),
        minPayout: (m['min_payout'] as num).toInt(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<List<Payout>?> fetchPayouts() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final rows = await _db
          .from('payout_requests')
          .select('id, amount, status, created_at')
          .eq('teacher_id', uid)
          .order('created_at', ascending: false);
      return [
        for (final r in rows)
          Payout(
            id: r['id'] as String,
            amount: (r['amount'] as num).toInt(),
            createdMs: DateTime.parse(r['created_at'] as String)
                .millisecondsSinceEpoch,
            paid: r['status'] == 'paid',
            rejected: r['status'] == 'rejected',
          ),
      ];
    } catch (_) {
      return null;
    }
  }

  /// [method]: baridimob | ccp | bank
  Future<bool> requestPayout({
    required int amount,
    required String method,
    required String account,
  }) async {
    if (_uid == null) return false;
    try {
      await _db.rpc(
        'request_payout',
        params: {'p_amount': amount, 'p_method': method, 'p_account': account},
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}

final payoutsRepositoryProvider =
    Provider<PayoutsRepository>((ref) => PayoutsRepository());