import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// طلب سحب ينتظر قرار الإدارة
class PendingPayout {
  final String id;
  final String name;
  final String email;
  final int amount;
  final String method; // baridimob | ccp | bank
  final String account;
  const PendingPayout({
    required this.id,
    required this.name,
    required this.email,
    required this.amount,
    required this.method,
    required this.account,
  });
}

/// تُستعمل مع Supabase فقط، والسيرفر يتحقق من أن الحساب مدير
class AdminPayoutsRepository {
  SupabaseClient get _db => Supabase.instance.client;

  Future<List<PendingPayout>> fetchPending() async {
    final rows = await _db.rpc('admin_payouts') as List<dynamic>;
    return [
      for (final r in rows)
        PendingPayout(
          id: r['id'] as String,
          name: (r['full_name'] as String?) ?? '',
          email: (r['email'] as String?) ?? '',
          amount: (r['amount'] as num).toInt(),
          method: r['method'] as String,
          account: r['account'] as String,
        ),
    ];
  }

  Future<bool> review(String id, {required bool paid}) async {
    try {
      await _db.rpc('review_payout', params: {'p_id': id, 'p_paid': paid});
      return true;
    } catch (_) {
      return false;
    }
  }
}

final adminPayoutsRepositoryProvider =
    Provider<AdminPayoutsRepository>((ref) => AdminPayoutsRepository());

final pendingPayoutsProvider =
    FutureProvider.autoDispose<List<PendingPayout>>(
  (ref) => ref.read(adminPayoutsRepositoryProvider).fetchPending(),
);