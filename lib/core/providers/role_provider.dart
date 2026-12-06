import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'settings_provider.dart';

/// دور المستخدم: 'student' أو 'teacher' (يُحفظ محلياً الآن، ويأتي من الحساب لاحقاً)
class RoleNotifier extends Notifier<String> {
  @override
  String build() =>
      ref.read(sharedPrefsProvider).getString('role') ?? 'student';

  void setRole(String role) {
    ref.read(sharedPrefsProvider).setString('role', role);
    state = role;
  }
}

final roleProvider = NotifierProvider<RoleNotifier, String>(RoleNotifier.new);

/// وجهة الدخول حسب الدور (تُستعمل بعد تسجيل الدخول / التحقق)
String homeRouteFor(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false).read(roleProvider) ==
            'teacher'
        ? '/teacher'
        : '/home';