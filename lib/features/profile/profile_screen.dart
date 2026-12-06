import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/learning_provider.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشة 24: الملف الشخصي والإعدادات
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final learning = ref.watch(learningProvider);
    final settings = ref.watch(settingsProvider);
    final primary = Theme.of(context).colorScheme.primary;

    final mine = courses.where((c) => learning.isPurchased(c.id)).toList();
    final done = mine.where((c) => learning.isCompleted(c.id)).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('navProfile')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          // البطاقة العلوية
          Container(
            padding: const EdgeInsets.all(16),
            decoration: _cardDecoration(context),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: primary.withValues(alpha: 0.12),
                  child: Icon(Icons.person_rounded, size: 36, color: primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mockUserName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        mockUserEmail,
                        style: TextStyle(fontSize: 12.5, color: context.subText),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // إحصائيات خفيفة
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  value: '${mine.length}',
                  label: context.tr('statCourses'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  value: '${mine.length - done}',
                  label: context.tr('inProgress'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatBox(
                  value: '$done',
                  label: context.tr('certificates'),
                ),
              ),
            ],
          ),

          _SectionTitle(context.tr('accountInfo')),
          Container(
            decoration: _cardDecoration(context),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.badge_outlined,
                  label: context.tr('fullName'),
                  value: mockUserName,
                ),
                Divider(height: 1, color: context.borderColor),
                _InfoRow(
                  icon: Icons.mail_outline_rounded,
                  label: context.tr('email'),
                  value: mockUserEmail,
                ),
              ],
            ),
          ),

          _SectionTitle(context.tr('settingsTitle')),
          Container(
            decoration: _cardDecoration(context),
            child: Column(
              children: [
                _NavTile(
                  icon: Icons.language_rounded,
                  title: context.tr('language'),
                  trailing:
                      AppStrings.languageNames[settings.locale.languageCode] ??
                          '',
                  onTap: () => _pickLanguage(context, ref),
                ),
                Divider(height: 1, color: context.borderColor),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.contrast_rounded, color: primary),
                          const SizedBox(width: 12),
                          Text(
                            context.tr('theme'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          showSelectedIcon: false,
                          segments: [
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text(context.tr('light')),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text(context.tr('dark')),
                            ),
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text(context.tr('system')),
                            ),
                          ],
                          selected: {settings.themeMode},
                          onSelectionChanged: (s) => ref
                              .read(settingsProvider.notifier)
                              .setThemeMode(s.first),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          _SectionTitle(context.tr('helpTitle')),
          Container(
            decoration: _cardDecoration(context),
            child: _NavTile(
              icon: Icons.help_outline_rounded,
              title: context.tr('helpCenter'),
              onTap: () => _showHelp(context),
            ),
          ),

          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () => _confirmLogout(context),
              icon: const Icon(Icons.logout_rounded),
              label: Text(context.tr('logout')),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.error,
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              '${context.tr('appVersion')} 1.0.0',
              style: TextStyle(fontSize: 11, color: context.subText),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration(BuildContext context) => BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      );

  void _pickLanguage(BuildContext context, WidgetRef ref) {
    final current = ref.read(settingsProvider).locale.languageCode;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final e in AppStrings.languageNames.entries)
              ListTile(
                title: Text(e.value),
                trailing:
                    e.key == current ? const Icon(Icons.check_rounded) : null,
                onTap: () {
                  ref.read(settingsProvider.notifier).setLocale(Locale(e.key));
                  Navigator.pop(sheetCtx);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showHelp(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(context.tr('helpCenter')),
        content: Text(context.tr('helpBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(context.tr('close')),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(context.tr('logout')),
        content: Text(context.tr('logoutConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(context.tr('logout')),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) context.go('/login');
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String value;
  final String label;
  const _StatBox({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 20,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: context.subText),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 11.5, color: context.subText),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;
  const _NavTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
                style: TextStyle(fontSize: 12.5, color: context.subText),
              ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: context.subText),
          ],
        ),
      ),
    );
  }
}