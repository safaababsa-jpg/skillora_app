import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/mock_teacher.dart';
import '../repositories/payouts_repository.dart';
import 'teacher_provider.dart';

/// أرقام شاشة الأرباح وسجل السحب.
class EarningsState {
  final int gross;
  final int share;
  final int available;
  final int platformPct;
  final int minimum;
  final List<Payout> payouts;

  const EarningsState({
    this.gross = 0,
    this.share = 0,
    this.available = 0,
    this.platformPct = platformSharePercent,
    this.minimum = minPayout,
    this.payouts = const [],
  });
}

class EarningsNotifier extends Notifier<EarningsState> {
  PayoutsRepository get _repo => ref.read(payoutsRepositoryProvider);

  @override
  EarningsState build() {
    if (_repo.isRemote) {
      Future.microtask(refreshFromServer);
      return const EarningsState();
    }
    // الوضع التجريبي: أرقام محلية
    return EarningsState(
      gross: totalGrossSales,
      share: teacherNetTotal,
      available: ref.watch(availableBalanceProvider),
      payouts: ref.watch(payoutsProvider),
    );
  }

  /// تحديث الأرقام والسجل من السيرفر
  Future<void> refreshFromServer() async {
    final balance = await _repo.fetchBalance();
    final payouts = await _repo.fetchPayouts();
    if (balance == null && payouts == null) return;
    state = EarningsState(
      gross: balance?.gross ?? state.gross,
      share: balance?.share ?? state.share,
      available: balance?.available ?? state.available,
      platformPct: balance?.platformPercent ?? state.platformPct,
      minimum: balance?.minPayout ?? state.minimum,
      payouts: payouts ?? state.payouts,
    );
  }

  /// طلب سحب. يرجع false إذا رفضه السيرفر.
  /// [method]: baridimob | ccp | bank
  Future<bool> request({
    required int amount,
    required String method,
    required String account,
  }) async {
    if (_repo.isRemote) {
      final ok = await _repo.requestPayout(
        amount: amount,
        method: method,
        account: account,
      );
      if (ok) await refreshFromServer();
      return ok;
    }
    ref.read(payoutsProvider.notifier).request(amount);
    return true;
  }
}

final earningsProvider =
    NotifierProvider<EarningsNotifier, EarningsState>(EarningsNotifier.new);