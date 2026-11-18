import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/onboarding_illustrations.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشة 2: الترحيب (3 صفحات)
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  static const _pages = [
    (scene: PlatformScene(), title: 'ob1Title', sub: 'ob1Sub'),
    (scene: SecureContentScene(), title: 'ob2Title', sub: 'ob2Sub'),
    (scene: PaymentScene(), title: 'ob3Title', sub: 'ob3Sub'),
  ];

  bool get _isLast => _index == _pages.length - 1;

  void _next() {
    if (_isLast) {
      context.go('/account-type');
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: _index > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                onPressed: () => _controller.previousPage(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOut,
                ),
              )
            : null,
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) {
                    final p = _pages[i];
                    return Column(
                      children: [
                        Expanded(
                          child: Center(child: FittedBox(child: p.scene)),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(p.title),
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(p.sub),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                      ],
                    );
                  },
                ),
              ),
              // النقاط
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pages.length, (i) {
                  final active = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? AppColors.accent
                          : (isDark ? AppColors.darkBorder : AppColors.border),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _next,
                child: Text(context.tr(_isLast ? 'startNow' : 'next')),
              ),
              const SizedBox(height: 4),
              Visibility(
                visible: !_isLast,
                maintainSize: true,
                maintainAnimation: true,
                maintainState: true,
                child: TextButton(
                  onPressed: () => context.go('/account-type'),
                  child: Text(context.tr('skip')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}