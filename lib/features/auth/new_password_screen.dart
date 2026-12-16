import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/role_provider.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/settings_buttons.dart';

/// كلمة مرور جديدة (بعد التحقق من رمز الاستعادة)
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _pass.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    setState(() => _busy = true);
    final res = await repo.updatePassword(_pass.text);
    if (!mounted) return;
    setState(() => _busy = false);

    final messenger = ScaffoldMessenger.of(context);
    if (!res.ok) {
      messenger.showSnackBar(SnackBar(content: Text(context.tr(res.errorKey!))));
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(context.tr('passwordUpdated'))),
    );
    // بعد التحقق من الرمز يكون المستخدم داخلاً: نوجّهه حسب دوره
    context.go(repo.isConfigured ? homeRouteFor(context) : '/login');
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(actions: const [LanguageButton(), ThemeButton()]),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    width: 104,
                    height: 104,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: primary.withValues(alpha: 0.10),
                    ),
                    child: Icon(Icons.lock_open_rounded, size: 54, color: primary),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.tr('newPasswordTitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr('newPasswordSubtitle'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                ),
                const SizedBox(height: 28),
                AppTextField(
                  controller: _pass,
                  hint: context.tr('password'),
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  validator: Validators.password(context),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _confirm,
                  hint: context.tr('confirmPassword'),
                  icon: Icons.lock_reset_rounded,
                  isPassword: true,
                  action: TextInputAction.done,
                  validator: Validators.match(context, _pass),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const ButtonSpinner()
                      : Text(context.tr('savePassword')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}