import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../providers/settings_provider.dart';

/// أيقونة تغيير اللغة 🌐
class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider).locale.languageCode;

    return PopupMenuButton<String>(
      tooltip: context.tr('language'),
      icon: const Icon(Icons.language_rounded),
      onSelected: (code) =>
          ref.read(settingsProvider.notifier).setLocale(Locale(code)),
      itemBuilder: (_) => AppStrings.languageNames.entries
          .map(
            (e) => PopupMenuItem<String>(
              value: e.key,
              child: Row(
                children: [
                  Expanded(child: Text(e.value)),
                  if (e.key == current)
                    const Icon(Icons.check_rounded, size: 18),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

/// أيقونة المود الصباحي / الليلي ☀️🌙
class ThemeButton extends ConsumerWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: context.tr('theme'),
      icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
      onPressed: () => ref
          .read(settingsProvider.notifier)
          .setThemeMode(isDark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}