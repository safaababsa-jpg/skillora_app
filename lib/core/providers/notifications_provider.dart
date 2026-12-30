import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/mock_notifications.dart';
import '../repositories/notifications_repository.dart';
import 'settings_provider.dart';

/// قائمة الإشعارات: من السيرفر مع تحديث كل دقيقة، أو تجريبية
class NotificationsNotifier extends Notifier<List<AppNotification>> {
  NotificationsRepository get _repo =>
      ref.read(notificationsRepositoryProvider);

  @override
  List<AppNotification> build() {
    if (!_repo.isRemote) return mockNotifications;
    final timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    ref.onDispose(timer.cancel);
    Future.microtask(refresh);
    return const [];
  }

  Future<void> refresh() async {
    if (!_repo.isRemote) return;
    final items = await _repo.fetch();
    if (items != null) state = items;
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, List<AppNotification>>(
  NotificationsNotifier.new,
);

/// ids الإشعارات المقروءة
class ReadNotificationsNotifier extends Notifier<Set<String>> {
  SharedPreferences get _prefs => ref.read(sharedPrefsProvider);
  NotificationsRepository get _repo =>
      ref.read(notificationsRepositoryProvider);

  final Set<String> _marked = {};

  @override
  Set<String> build() {
    if (_repo.isRemote) {
      final items = ref.watch(notificationsProvider);
      return {
        ..._marked,
        for (final n in items)
          if (n.isRead) n.id,
      };
    }
    return (_prefs.getStringList('notif_read') ?? <String>[]).toSet();
  }

  void _save(Set<String> value) {
    if (_repo.isRemote) {
      _marked.addAll(value);
    } else {
      _prefs.setStringList('notif_read', value.toList());
    }
    state = value;
  }

  void markRead(String id) {
    if (state.contains(id)) return;
    _save({...state, id});
    _repo.markRead(id);
  }

  void markAllRead() {
    _save({...state, for (final n in ref.read(notificationsProvider)) n.id});
    _repo.markRead();
  }
}

final readNotificationsProvider =
    NotifierProvider<ReadNotificationsNotifier, Set<String>>(
  ReadNotificationsNotifier.new,
);

/// عدد غير المقروء (للشارة)
final unreadCountProvider = Provider<int>((ref) {
  final read = ref.watch(readNotificationsProvider);
  return ref
      .watch(notificationsProvider)
      .where((n) => !read.contains(n.id))
      .length;
});