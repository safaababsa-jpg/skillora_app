import 'package:flutter/material.dart';
import '../app_colors.dart';

/// إشعار تجريبي - يتبدل ببيانات السيرفر (مع Supabase).
class AppNotification {
  final String id;
  final String titleKey;
  final String bodyKey; // يمكن أن يحتوي {c} = عنوان الدورة
  final IconData icon;
  final Color color;
  final bool isOffer; // true = تبويب العروض، false = تبويب المهام
  final int minutesAgo;
  final String? courseId;
  final String? route; // الوجهة عند الضغط
  // حقول تأتي من السيرفر
  final String? courseTitle;
  final String? amount;
  final String? reasonKey;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.titleKey,
    required this.bodyKey,
    required this.icon,
    required this.color,
    required this.minutesAgo,
    this.isOffer = false,
    this.courseId,
    this.route,
    this.courseTitle,
    this.amount,
    this.reasonKey,
    this.isRead = false,
  });
}

const mockNotifications = <AppNotification>[
  AppNotification(
    id: 'n1',
    titleKey: 'ntNewLessonT',
    bodyKey: 'ntNewLessonB',
    icon: Icons.play_circle_rounded,
    color: AppColors.primaryLight,
    minutesAgo: 25,
    courseId: '1',
    route: '/course/1',
  ),
  AppNotification(
    id: 'n2',
    titleKey: 'ntOfferT',
    bodyKey: 'ntOfferB',
    icon: Icons.local_offer_rounded,
    color: AppColors.accent,
    minutesAgo: 120,
    isOffer: true,
    route: '/search?cat=design',
  ),
  AppNotification(
    id: 'n3',
    titleKey: 'ntCertT',
    bodyKey: 'ntCertB',
    icon: Icons.workspace_premium_rounded,
    color: AppColors.success,
    minutesAgo: 60 * 26,
    courseId: '1',
    route: '/certificate/1',
  ),
  AppNotification(
    id: 'n4',
    titleKey: 'ntLiveT',
    bodyKey: 'ntLiveB',
    icon: Icons.sensors_rounded,
    color: AppColors.error,
    minutesAgo: 60 * 30,
    courseId: '2',
    route: '/course/2',
  ),
  AppNotification(
    id: 'n5',
    titleKey: 'ntOffer2T',
    bodyKey: 'ntOffer2B',
    icon: Icons.local_offer_rounded,
    color: AppColors.accent,
    minutesAgo: 60 * 24 * 2,
    isOffer: true,
    route: '/search?cat=languages',
  ),
  AppNotification(
    id: 'n6',
    titleKey: 'ntContinueT',
    bodyKey: 'ntContinueB',
    icon: Icons.trending_up_rounded,
    color: AppColors.primaryLight,
    minutesAgo: 60 * 24 * 4,
    courseId: '1',
    route: '/progress/1',
  ),
];