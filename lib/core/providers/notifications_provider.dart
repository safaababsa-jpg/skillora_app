import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_notifications.dart';
import 'settings_provider.dart';

/// ids الإشعارات المقروءة (تُحفظ محلياً).
class ReadNotificationsNotifier extends Notifier<Set<String>> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);

  @override
  Set<String> build() =>
      (_prefs.getStringList('notif_read') ?? <String>[]).toSet();

  void _save(Set<String> value) {
    _prefs.setStringList('notif_read', value.toList());
    state = value;
  }

  void markRead(String id) {
    if (state.contains(id)) return;
    _save({...state, id});
  }

  void markAllRead() => _save({for (final n in mockNotifications) n.id});
}

final readNotificationsProvider =
    NotifierProvider<ReadNotificationsNotifier, Set<String>>(
  ReadNotificationsNotifier.new,
);

/// عدد غير المقروء (للشارة على الشريط السفلي)
final unreadCountProvider = Provider<int>((ref) {
  final read = ref.watch(readNotificationsProvider);
  return mockNotifications.where((n) => !read.contains(n.id)).length;
}
)return mockNotifications.where((n) => !read.contains(n.id)).length;
};