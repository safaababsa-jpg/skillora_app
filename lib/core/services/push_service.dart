import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../providers/notifications_provider.dart';
import '../providers/settings_provider.dart';
import '../router/app_router.dart';

bool _ready = false;

/// يُستدعى مرة في main. على الويب أو بدون إعداد Firebase لا يفعل شيئاً.
Future<void> initPush() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  if (!SupabaseConfig.isConfigured) return;
  try {
    await Firebase.initializeApp(); // يقرأ google-services.json
    _ready = true;
  } catch (e) {
    debugPrint('Push disabled: $e');
  }
}

/// يربط الجهاز بالحساب ويستقبل الإشعارات
final pushProvider = Provider<void>((ref) {
  if (!_ready) return;
  final messaging = FirebaseMessaging.instance;
  final db = Supabase.instance.client;

  Future<void> register() async {
    if (db.auth.currentUser == null) return;
    try {
      await messaging.requestPermission();
      final token = await messaging.getToken();
      if (token == null) return;
      await db.rpc('register_device', params: {
        'p_token': token,
        'p_lang': ref.read(settingsProvider).locale.languageCode,
      });
    } catch (e) {
      debugPrint('Push register failed: $e');
    }
  }

  final subs = <StreamSubscription<dynamic>>[
    db.auth.onAuthStateChange.listen((state) async {
      if (state.event == AuthChangeEvent.signedIn ||
          state.event == AuthChangeEvent.initialSession) {
        await register();
      } else if (state.event == AuthChangeEvent.signedOut) {
        // يبطل الرمز حتى لا تصل إشعارات الحساب السابق
        try {
          await messaging.deleteToken();
        } catch (_) {}
      }
    }),
    messaging.onTokenRefresh.listen((_) => register()),
    // التطبيق مفتوح: حدّث القائمة والشارة
    FirebaseMessaging.onMessage.listen(
      (_) => ref.read(notificationsProvider.notifier).refresh(),
    ),
    // ضغط على الإشعار والتطبيق في الخلفية
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final route = message.data['route'] as String?;
      if (route != null) appRouter.push(route);
    }),
  ];

  ref.listen(
    settingsProvider.select((s) => s.locale.languageCode),
    (_, __) => register(),
  );
  ref.onDispose(() {
    for (final s in subs) {
      s.cancel();
    }
  });
});