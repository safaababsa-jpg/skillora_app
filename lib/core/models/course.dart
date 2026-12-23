import 'package:flutter/material.dart';

class Category {
  final String id;
  final String nameKey; // مفتاح الترجمة
  final IconData icon;
  final Color color;

  const Category({
    required this.id,
    required this.nameKey,
    required this.icon,
    required this.color,
  });
}

enum LessonType { video, pdf, live }

class Lesson {
  final String id;
  final String title;
  final LessonType type;
  final int minutes;
  final bool free; // درس مجاني للمعاينة
  final String? filePath; // مسار الملف في المخزن الخاص (PDF)

  const Lesson({
    required this.id,
    required this.title,
    required this.type,
    this.minutes = 0,
    this.free = false,
    this.filePath,
  });
}

class Chapter {
  final String title;
  final List<Lesson> lessons;

  const Chapter({required this.title, required this.lessons});
}

class Course {
  final String id;
  final String title;
  final String teacher;
  final String categoryId;
  final double rating;
  final int reviews;
  final int price; // بالدينار الجزائري
  final int? oldPrice;
  final int hours;
  final String? coverUrl; // صورة الغلاف (من Supabase Storage)

  const Course({
    required this.id,
    required this.title,
    required this.teacher,
    required this.categoryId,
    required this.rating,
    required this.reviews,
    required this.price,
    required this.hours,
    this.oldPrice,
    this.coverUrl,
  });
}