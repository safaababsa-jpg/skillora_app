import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../repositories/verification_repository.dart';
import 'settings_provider.dart';

/// حالات توثيق الأستاذ
enum VerifStatus { none, review, approved, flagged, rejected }

String verifLabelKey(VerifStatus s) => switch (s) {
      VerifStatus.none => 'tVsNone',
      VerifStatus.review => 'tVsReview',
      VerifStatus.approved => 'tVsApproved',
      VerifStatus.flagged => 'tVsFlagged',
      VerifStatus.rejected => 'tVsRejected',
    };

class VerificationState {
  final VerifStatus status;
  final List<bool> docs; // [شهادة جامعية، هوية، وثيقة مهنية]
  final String? rejectReason; // سبب الرفض من المدير

  const VerificationState({
    required this.status,
    required this.docs,
    this.rejectReason,
  });

  bool get allPicked => docs.every((d) => d);
  bool get editable =>
      status == VerifStatus.none || status == VerifStatus.rejected;

  VerificationState copyWith({
    VerifStatus? status,
    List<bool>? docs,
    String? rejectReason,
    bool clearReason = false,
  }) =>
      VerificationState(
        status: status ?? this.status,
        docs: docs ?? this.docs,
        rejectReason: clearReason ? null : (rejectReason ?? this.rejectReason),
      );
}

/// مع Supabase: الوثائق تُرفع إلى مخزن خاص والحالة من السيرفر (يقرّرها المدير).
/// بدونه: محاكاة محلية كما كانت.
class VerificationNotifier extends Notifier<VerificationState> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);
  VerificationRepository get _repo => ref.read(verificationRepositoryProvider);

  // الوثائق المختارة (تبقى في الذاكرة حتى الإرسال)
  final List<PickedDoc?> _picked = [null, null, null];

  @override
  VerificationState build() {
    if (_repo.isRemote) {
      Future.microtask(refreshFromServer);
      return const VerificationState(
        status: VerifStatus.none,
        docs: [false, false, false],
      );
    }
    final name = _prefs.getString('verif_status') ?? 'none';
    final raw = _prefs.getString('verif_docs') ?? '000';
    return VerificationState(
      status: VerifStatus.values.firstWhere(
        (s) => s.name == name,
        orElse: () => VerifStatus.none,
      ),
      docs: [for (var i = 0; i < 3; i++) i < raw.length && raw[i] == '1'],
    );
  }

  void _save(VerificationState s) {
    _prefs.setString('verif_status', s.status.name);
    _prefs.setString('verif_docs', s.docs.map((d) => d ? '1' : '0').join());
    state = s;
  }

  static VerifStatus _fromServer(String s) => switch (s) {
        'pending' => VerifStatus.review,
        'approved' => VerifStatus.approved,
        'flagged' => VerifStatus.flagged,
        'rejected' => VerifStatus.rejected,
        _ => VerifStatus.none,
      };

  /// تحميل حالة الطلب من السيرفر
  Future<void> refreshFromServer() async {
    final info = await _repo.fetchMine();
    if (info == null) return;
    final status = _fromServer(info.status);
    final editable = status == VerifStatus.none || status == VerifStatus.rejected;
    state = VerificationState(
      status: status,
      // بعد التقديم تُعتبر الوثائق الثلاث مرفوعة، وقبله حسب ما اختاره الأستاذ
      docs: [for (var i = 0; i < 3; i++) editable ? _picked[i] != null : true],
      rejectReason: status == VerifStatus.rejected ? info.rejectReason : null,
    );
  }

  /// الوضع التجريبي: تبديل اختيار وثيقة (محاكاة)
  void togglePick(int i) {
    if (!state.editable) return;
    final d = [...state.docs];
    d[i] = !d[i];
    _save(state.copyWith(docs: d));
  }

  /// مع Supabase: اختيار ملف حقيقي للوثيقة رقم [i]
  void pickDocument(int i, PickedDoc doc) {
    if (!state.editable) return;
    _picked[i] = doc;
    final d = [...state.docs];
    d[i] = true;
    state = state.copyWith(docs: d);
  }

  /// يرجع false إذا فشل الرفع أو التقديم
  Future<bool> submit() async {
    if (!state.editable || !state.allPicked) return false;

    if (!_repo.isRemote) {
      _save(state.copyWith(status: VerifStatus.review));
      return true;
    }

    final paths = <String>[];
    for (final doc in _picked) {
      if (doc == null) return false;
      final path = await _repo.uploadDoc(doc);
      if (path == null) return false;
      paths.add(path);
    }
    final ok = await _repo.submit(paths);
    if (!ok) return false;
    for (var i = 0; i < _picked.length; i++) {
      _picked[i] = null;
    }
    state = state.copyWith(
      status: VerifStatus.review,
      docs: [true, true, true],
      clearReason: true,
    );
    return true;
  }

  /// محاكاة الحالة (للتجربة فقط في الوضع التجريبي)
  void setStatus(VerifStatus s) {
    _save(state.copyWith(
      status: s,
      docs: s == VerifStatus.rejected ? [false, false, false] : state.docs,
    ));
  }
}

final verificationProvider =
    NotifierProvider<VerificationNotifier, VerificationState>(
  VerificationNotifier.new,
);

/// حالة مشبوهة تنتظر المراجعة البشرية النهائية
class AdminCase {
  final String id;
  final String name;
  final String reasonKey;
  final String decision; // pending | approved | rejected

  const AdminCase({
    required this.id,
    required this.name,
    required this.reasonKey,
    this.decision = 'pending',
  });

  AdminCase withDecision(String d) =>
      AdminCase(id: id, name: name, reasonKey: reasonKey, decision: d);
}

class AdminCasesNotifier extends Notifier<List<AdminCase>> {
  @override
  List<AdminCase> build() => const [
        AdminCase(id: 'a1', name: 'نبيل عمراني', reasonKey: 'tReasonMismatch'),
        AdminCase(id: 'a2', name: 'هدى بوعلام', reasonKey: 'tReasonBlurry'),
        AdminCase(id: 'a3', name: 'عماد تواتي', reasonKey: 'tReasonDuplicate'),
      ];

  void decide(String id, bool approved) => state = [
        for (final c in state)
          if (c.id == id) c.withDecision(approved ? 'approved' : 'rejected') else c,
      ];
}

final adminCasesProvider =
    NotifierProvider<AdminCasesNotifier, List<AdminCase>>(
  AdminCasesNotifier.new,
);