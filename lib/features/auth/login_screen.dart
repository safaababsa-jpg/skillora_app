import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/role_provider.dart';
import '../../core/providers/session_reset.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/skillora_logo.dart';

/// الشاشة 6: تسجيل الدخول
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _remember = true;
  bool _busy = false;

  void _msg(String key) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    final id = _id.text.trim();

    // الدخول برقم الهاتف يحتاج خدمة SMS (لاحقاً)
    if (repo.isConfigured && !id.contains('@')) {
      _msg('phoneLoginSoon');
      return;
    }

    setState(() => _busy = true);
    final res = await repo.signIn(id, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);

    if (!res.ok) {
      _msg(res.errorKey!);
      return;
    }
    if (res.role != null) {
      ref.read(roleProvider.notifier).setRole(res.role!);
    }
    resetUserData(ref);
    context.go(homeRouteFor(context));
  }

  @override
  void dispose() {
    _id.dispose();
    _pass.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/account-type'),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: SkilloraLogo(size: 76)),
                const SizedBox(height: 12),
                Text(
                  context.tr('welcomeBack'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  controller: _id,
                  hint: context.tr('emailOrPhone'),
                  icon: Icons.person_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.emailOrPhone(context),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _pass,
                  hint: context.tr('password'),
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  action: TextInputAction.done,
                  validator: Validators.required(context),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Checkbox(
                      value: _remember,
                      activeColor: primary,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                    ),
                    Expanded(child: Text(context.tr('rememberMe'))),
                    TextButton(
                      onPressed: () => context.push('/forgot-password'),
                      child: Text(context.tr('forgotPassword')),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const ButtonSpinner()
                      : Text(context.tr('login')),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(child: Divider()),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        context.tr('or'),
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.darkTextSecondary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 20),
                // تصميم فقط حالياً - تُربط في مرحلة لاحقة
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Text(
                    'G',
                    style: TextStyle(
                      color: Color(0xFF4285F4),
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  label: Text(context.tr('continueGoogle')),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.apple, size: 24),
                  label: Text(context.tr('continueApple')),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(context.tr('noAccount')),
                    TextButton(
                      onPressed: () => context.go('/account-type'),
                      child: Text(
                        context.tr('createAccount'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}