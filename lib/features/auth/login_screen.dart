import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/skillora_logo.dart';

/// الشاشة 6: تسجيل الدخول
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _id = TextEditingController();
  final _pass = TextEditingController();
  bool _remember = true;

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.go('/home');
    }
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
                  onPressed: _submit,
                  child: Text(context.tr('login')),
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
                // تصميم فقط حالياً - نربطها بـ Firebase في آخر مرحلة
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