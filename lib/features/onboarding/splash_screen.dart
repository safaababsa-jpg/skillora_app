import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/role_provider.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/repositories/catalog_repository.dart';
import '../../core/widgets/skillora_logo.dart';

/// الشاشة 1: البداية
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _start();
  }

  /// نعرض الشاشة 2.5 ثانية، وبالتوازي نحمّل الكتالوج من السيرفر
  Future<void> _start() async {
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 2500)),
      CatalogRepository.loadCatalog(),
    ]);
    if (!mounted) return;
    // جلسة محفوظة: ندخل مباشرة حسب الدور
    context.go(AuthRepository.hasSession ? homeRouteFor(context) : '/onboarding');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 80),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SkilloraLogo(size: 110),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      context.tr('tagline'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // الموجة السفلية
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 170,
            child: CustomPaint(
              painter: _WavePainter(
                color: isDark ? AppColors.primaryLight : AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final Color color;
  _WavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // خط برتقالي خلف الموجة
    final orange = Path()
      ..moveTo(0, h * 0.50)
      ..quadraticBezierTo(w * 0.30, h * 0.05, w * 0.65, h * 0.35)
      ..quadraticBezierTo(w * 0.85, h * 0.52, w, h * 0.25)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(orange, Paint()..color = AppColors.accent);

    // الموجة الزرقاء
    final blue = Path()
      ..moveTo(0, h * 0.62)
      ..quadraticBezierTo(w * 0.30, h * 0.20, w * 0.65, h * 0.48)
      ..quadraticBezierTo(w * 0.85, h * 0.64, w, h * 0.38)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(blue, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _WavePainter old) => old.color != color;
}