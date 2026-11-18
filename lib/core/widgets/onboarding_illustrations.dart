import 'package:flutter/material.dart';
import '../app_colors.dart';

const _navyGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1E4FA3), Color(0xFF0B2F6B)],
);

const _orangeGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFFFFB04F), Color(0xFFFF7A00)],
);

bool _dark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

/// إطار مشترك لكل المشاهد
class _Scene extends StatelessWidget {
  final List<Widget> children;
  const _Scene({required this.children});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SizedBox(
      width: 320,
      height: 300,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // هالة الخلفية
          Center(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    primary.withValues(alpha: 0.14),
                    primary.withValues(alpha: 0.02),
                  ],
                ),
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

/// بطاقة عائمة بظل ناعم
class _FloatCard extends StatelessWidget {
  final double width;
  final double height;
  final double rotate;
  final Widget child;

  const _FloatCard({
    required this.width,
    required this.height,
    required this.child,
    this.rotate = 0,
  });

  @override
  Widget build(BuildContext context) {
    final dark = _dark(context);
    return Transform.rotate(
      angle: rotate,
      child: Container(
        width: width,
        height: height,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: dark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: dark ? AppColors.darkBorder : AppColors.border,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const _IconBadge({required this.icon, required this.color, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.56),
    );
  }
}

class _Bar extends StatelessWidget {
  final double width;
  const _Bar(this.width);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: 6,
      decoration: BoxDecoration(
        color: _dark(context) ? AppColors.darkBorder : AppColors.border,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

/// المشهد 1: منصة تعليمية متكاملة
class PlatformScene extends StatelessWidget {
  const PlatformScene({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    return _Scene(
      children: [
        // مشغّل الفيديو
        Positioned(
          left: 50,
          top: 80,
          child: Container(
            width: 220,
            height: 140,
            decoration: BoxDecoration(
              gradient: _navyGradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B2F6B).withValues(alpha: 0.35),
                  blurRadius: 24,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Stack(
              children: [
                Center(
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      gradient: _orangeGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'HD',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Stack(
                    children: [
                      Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: 0.45,
                        child: Container(
                          height: 5,
                          decoration: BoxDecoration(
                            color: AppColors.accent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // أعلى اليسار: برمجة
        Positioned(
          left: 6,
          top: 20,
          child: _FloatCard(
            width: 66,
            height: 66,
            rotate: -0.08,
            child: _IconBadge(icon: Icons.code_rounded, color: primary),
          ),
        ),
        // أعلى اليمين: تقييم
        Positioned(
          right: 2,
          top: 34,
          child: _FloatCard(
            width: 112,
            height: 44,
            rotate: 0.06,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                5,
                (_) => const Icon(
                  Icons.star_rounded,
                  color: AppColors.star,
                  size: 17,
                ),
              ),
            ),
          ),
        ),
        // أسفل اليسار: ملفات
        Positioned(
          left: 0,
          bottom: 26,
          child: _FloatCard(
            width: 104,
            height: 56,
            rotate: 0.05,
            child: Row(
              children: [
                _IconBadge(
                  icon: Icons.menu_book_rounded,
                  color: primary,
                  size: 32,
                ),
                const SizedBox(width: 8),
                const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [_Bar(30), SizedBox(height: 6), _Bar(20)],
                ),
              ],
            ),
          ),
        ),
        // أسفل اليمين: شهادة
        Positioned(
          right: 8,
          bottom: 14,
          child: const _FloatCard(
            width: 66,
            height: 66,
            rotate: -0.06,
            child: _IconBadge(
              icon: Icons.workspace_premium_rounded,
              color: AppColors.accent,
            ),
          ),
        ),
      ],
    );
  }
}

/// المشهد 2: محتوى محمي وجودة عالية
class SecureContentScene extends StatelessWidget {
  const SecureContentScene({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final dark = _dark(context);

    return _Scene(
      children: [
        // الدرع المركزي
        Center(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 196,
                height: 196,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: primary.withValues(alpha: 0.25),
                    width: 2,
                  ),
                ),
              ),
              Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  gradient: _navyGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0B2F6B).withValues(alpha: 0.35),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  color: Colors.white,
                  size: 70,
                ),
              ),
              Positioned(
                right: 6,
                bottom: 10,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: _orangeGradient,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          dark ? AppColors.darkBackground : Colors.white,
                      width: 3,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
        ),
        // فيديو HD
        Positioned(
          left: 0,
          top: 22,
          child: _FloatCard(
            width: 100,
            height: 54,
            rotate: -0.07,
            child: Row(
              children: [
                _IconBadge(
                  icon: Icons.play_circle_fill_rounded,
                  color: primary,
                  size: 32,
                ),
                const SizedBox(width: 8),
                const Text(
                  'HD',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
        // PDF
        Positioned(
          right: 0,
          top: 30,
          child: _FloatCard(
            width: 100,
            height: 54,
            rotate: 0.07,
            child: Row(
              children: [
                const _IconBadge(
                  icon: Icons.picture_as_pdf_rounded,
                  color: AppColors.error,
                  size: 32,
                ),
                const SizedBox(width: 8),
                const Text(
                  'PDF',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
        // بث مباشر
        Positioned(
          left: 6,
          bottom: 28,
          child: _FloatCard(
            width: 96,
            height: 46,
            rotate: 0.05,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.circle, color: AppColors.error, size: 10),
                SizedBox(width: 8),
                Text(
                  'LIVE',
                  style: TextStyle(
                    color: AppColors.error,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
        // حماية من النسخ
        Positioned(
          right: 10,
          bottom: 22,
          child: _FloatCard(
            width: 62,
            height: 62,
            rotate: -0.06,
            child: _IconBadge(
              icon: Icons.visibility_off_rounded,
              color: primary,
            ),
          ),
        ),
      ],
    );
  }
}

/// المشهد 3: دفع إلكتروني وشهادات
class PaymentScene extends StatelessWidget {
  const PaymentScene({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = _dark(context);

    return _Scene(
      children: [
        // بطاقة الدفع
        Positioned(
          left: 22,
          top: 34,
          child: Transform.rotate(
            angle: -0.12,
            child: Container(
              width: 204,
              height: 126,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: _navyGradient,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0B2F6B).withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 34,
                          height: 24,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFD27A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const Icon(
                          Icons.contactless_rounded,
                          color: Colors.white70,
                          size: 24,
                        ),
                      ],
                    ),
                    const Text(
                      '••••  ••••  ••••  2500',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        // علامة النجاح
        Positioned(
          right: 22,
          top: 20,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.success,
              shape: BoxShape.circle,
              border: Border.all(
                color: dark ? AppColors.darkBackground : Colors.white,
                width: 4,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.success.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
          ),
        ),
        // الشهادة
        Positioned(
          right: 18,
          bottom: 18,
          child: _FloatCard(
            width: 196,
            height: 116,
            rotate: 0.07,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(
                  Icons.workspace_premium_rounded,
                  color: AppColors.accent,
                  size: 40,
                ),
                SizedBox(height: 8),
                _Bar(90),
                SizedBox(height: 6),
                _Bar(60),
              ],
            ),
          ),
        ),
      ],
    );
  }
}