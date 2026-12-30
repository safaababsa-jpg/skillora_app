import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/data/mock_notifications.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/notifications_provider.dart';
import '../../core/providers/earnings_provider.dart';
import '../../core/providers/teacher_stats_provider.dart';
import '../../core/providers/verification_provider.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';

/// الشاشة 23: الإشعارات (الكل / المهام / العروض)
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(notificationsProvider.notifier).refresh(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final read = ref.watch(readNotificationsProvider);
    final all = ref.watch(notificationsProvider);
    final items = all.where((n) {
      if (_tab == 1) return !n.isOffer;
      if (_tab == 2) return n.isOffer;
      return true;
    }).toList();
    final hasUnread = all.any((n) => !read.contains(n.id));

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('navNotifications')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: 0, label: Text(context.tr('notifAll'))),
                  ButtonSegment(
                    value: 1,
                    label: Text(context.tr('notifTasks')),
                  ),
                  ButtonSegment(
                    value: 2,
                    label: Text(context.tr('notifOffers')),
                  ),
                ],
                selected: {_tab},
                onSelectionChanged: (s) => setState(() => _tab = s.first),
              ),
            ),
          ),
          if (hasUnread)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextButton.icon(
                  onPressed: () =>
                      ref.read(readNotificationsProvider.notifier).markAllRead(),
                  icon: const Icon(Icons.done_all_rounded, size: 18),
                  label: Text(context.tr('markAllRead')),
                ),
              ),
            )
          else
            const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(notificationsProvider.notifier).refresh(),
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 100),
                        EmptyState(
                          icon: Icons.notifications_none_rounded,
                          text: context.tr('noNotifications'),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _NotificationTile(
                        item: items[i],
                        unread: !read.contains(items[i].id),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

String _ago(BuildContext context, int minutes) {
  if (minutes < 60) {
    return context.tr('minAgo').replaceAll('{n}', '$minutes');
  }
  if (minutes < 1440) {
    return context.tr('hourAgo').replaceAll('{n}', '${minutes ~/ 60}');
  }
  return context.tr('dayAgo').replaceAll('{n}', '${minutes ~/ 1440}');
}

class _NotificationTile extends ConsumerWidget {
  final AppNotification item;
  final bool unread;
  const _NotificationTile({required this.item, required this.unread});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var body = context.tr(item.bodyKey);
    final course = item.courseTitle ??
        (item.courseId == null ? null : courseById(item.courseId!).title);
    if (course != null) body = body.replaceAll('{c}', course);
    if (item.amount != null) {
      body = body.replaceAll('{a}', '${item.amount} ${context.tr('currency')}');
    }
    if (item.reasonKey != null) {
      body = body.replaceAll('{r}', context.tr(item.reasonKey!));
    }

    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        ref.read(readNotificationsProvider.notifier).markRead(item.id);
        final route = item.route;
        if (route == null) return;
        // حدّث بيانات الشاشة المقصودة قبل فتحها
        if (route == '/teacher/verify') ref.invalidate(verificationProvider);
        if (route == '/teacher/earnings') ref.invalidate(earningsProvider);
        if (route == '/teacher/students') {
          ref.invalidate(teacherStatsProvider);
        }
        // تبويبات الأستاذ تُفتح بـ go
        if (route == '/teacher/students' || route == '/teacher/earnings') {
          context.go(route);
        } else {
          context.push(route);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: unread
              ? item.color.withValues(alpha: 0.07)
              : context.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: unread
                ? item.color.withValues(alpha: 0.35)
                : context.borderColor,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: item.color, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr(item.titleKey),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      if (unread)
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: context.subText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _ago(context, item.minutesAgo),
                    style: TextStyle(fontSize: 11, color: context.subText),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}