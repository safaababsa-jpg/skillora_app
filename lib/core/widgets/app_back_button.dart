import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// زر الرجوع الموحد.
/// إذا كانت هناك شاشة سابقة يرجع إليها، وإلا يذهب إلى [fallback].
/// السهم ينقلب تلقائياً في العربية (RTL).
class AppBackButton extends StatelessWidget {
  final String fallback;
  final Color? color;

  const AppBackButton({super.key, this.fallback = '/home', this.color});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: color),
      onPressed: () {
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(fallback);
        }
      },
    );
  }
}