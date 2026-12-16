import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  const VerificationState({required this.status, required this.docs});

  bool get allPicked => docs.every((d) => d);
  bool get editable =>
      status == VerifStatus.none || status == VerifStatus.rejected;

  VerificationState copyWith({VerifStatus? status, List<bool>? docs}) =>
      VerificationState(status: status ?? this.status, docs: docs ?? this.docs);
}

/// ملاحظة: اختيار الملفات هنا محاكاة. الرفع الحقيقي والفحص الذكي مع الباكند.
class VerificationNotifier extends Notifier<VerificationState> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  VerificationState build() {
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

  void togglePick(int i) {
    if (!state.editable) return;
    final d = [...state.docs];
    d[i] = !d[i];
    _save(state.copyWith(docs: d));
  }

  void submit() {
    if (!state.editable || !state.allPicked) return;
    _save(state.copyWith(status: VerifStatus.review));
  }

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