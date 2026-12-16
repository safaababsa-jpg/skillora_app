import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشتان 4 و 5: إنشاء حساب (طالب / أستاذ)
class RegisterScreen extends ConsumerStatefulWidget {
  final String role; // 'student' | 'teacher'
  const RegisterScreen({super.key, required this.role});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _spec = TextEditingController();
  final _pass = TextEditingController();
  final _confirm = TextEditingController();

  bool _busy = false;

  bool get _isTeacher => widget.role == 'teacher';

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final res = await ref.read(authRepositoryProvider).signUp(
          email: _email.text,
          password: _pass.text,
          fullName: _name.text,
          role: widget.role,
          phone: _isTeacher ? _phone.text : null,
          specialization: _isTeacher ? _spec.text : null,
        );
    if (!mounted) return;
    setState(() => _busy = false);

    if (!res.ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.tr(res.errorKey!))));
      return;
    }
    context.push(
      Uri(path: '/otp', queryParameters: {'email': _email.text.trim()})
          .toString(),
    );
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _spec, _pass, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(_isTeacher ? 'createTeacherAccount' : 'createStudentAccount'),
        ),
        leading: const AppBackButton(fallback: '/account-type'),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),
                AppTextField(
                  controller: _name,
                  hint: context.tr('fullName'),
                  icon: Icons.person_outline_rounded,
                  validator: Validators.required(context),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  controller: _email,
                  hint: context.tr('email'),
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email(context),
                ),
                if (_isTeacher) ...[
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: _phone,
                    hint: context.tr('phone'),
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone(context),
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    controller: _spec,
                    hint: context.tr('specialization'),
                    icon: Icons.work_outline_rounded,
                    validator: Validators.required(context),
                  ),
                ],
                const SizedBox(height: 14),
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
                      : Text(context.tr('createAccount')),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(context.tr('haveAccount')),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: Text(
                        context.tr('login'),
                        style: TextStyle(
                          color: primary,
                          fontWeight: FontWeight.w700,
                        ),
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