import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/role_provider.dart';
import '../../core/providers/session_reset.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/settings_buttons.dart';

/// الشاشة 7/8: التحقق من الهوية برمز من 6 أرقام
class OtpScreen extends ConsumerStatefulWidget {
  final String email;
  final bool recovery; // true = استعادة كلمة المرور، false = تأكيد التسجيل
  const OtpScreen({super.key, this.email = '', this.recovery = false});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  static const _len = 6;
  final _ctrls = List.generate(_len, (_) => TextEditingController());
  final _nodes = List.generate(_len, (_) => FocusNode());
  Timer? _timer;
  int _seconds = 60;
  bool _busy = false;

  bool get _complete => _ctrls.every((c) => c.text.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _msg(String key) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.tr(key))));
  }

  Future<void> _verify() async {
    final repo = ref.read(authRepositoryProvider);
    setState(() => _busy = true);
    final res = await repo.verifyCode(
      email: widget.email,
      code: _ctrls.map((c) => c.text).join(),
      recovery: widget.recovery,
    );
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
    context.go(widget.recovery ? '/new-password' : homeRouteFor(context));
  }

  Future<void> _resend() async {
    final res = await ref
        .read(authRepositoryProvider)
        .resendCode(widget.email, recovery: widget.recovery);
    if (!mounted) return;
    if (!res.ok) {
      _msg(res.errorKey!);
      return;
    }
    _msg('codeResent');
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      if (_seconds <= 1) {
        t.cancel();
        setState(() => _seconds = 0);
      } else {
        setState(() => _seconds--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _ctrls) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/login'),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primary.withValues(alpha: 0.10),
                ),
                child: Icon(Icons.verified_user_rounded,
                    size: 54, color: primary),
              ),
              const SizedBox(height: 24),
              Text(
                context.tr('verifyTitle'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('verifySubtitle'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.textSecondary,
                    ),
              ),
              if (widget.email.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  widget.email,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
              const SizedBox(height: 32),
              // الأرقام دائماً من اليسار لليمين
              Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_len, (i) {
                    return Container(
                      width: 46,
                      height: 56,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      child: TextField(
                        controller: _ctrls[i],
                        focusNode: _nodes[i],
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        maxLength: 1,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                        decoration: const InputDecoration(
                          counterText: '',
                          contentPadding: EdgeInsets.zero,
                        ),
                        onChanged: (v) {
                          if (v.isNotEmpty && i < _len - 1) {
                            _nodes[i + 1].requestFocus();
                          } else if (v.isEmpty && i > 0) {
                            _nodes[i - 1].requestFocus();
                          }
                          setState(() {});
                        },
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(height: 32),
              FilledButton(
                onPressed: (_complete && !_busy) ? _verify : null,
                child: _busy ? const ButtonSpinner() : Text(context.tr('verify')),
              ),
              const SizedBox(height: 16),
              _seconds > 0
                  ? Text(
                      context
                          .tr('resendIn')
                          .replaceAll('{s}', _seconds.toString()),
                      style: TextStyle(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.textSecondary,
                      ),
                    )
                  : TextButton(
                      onPressed: _resend,
                      child: Text(context.tr('resendCode')),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}