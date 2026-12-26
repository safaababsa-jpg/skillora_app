import 'package:flutter/material.dart';
import '../models/course.dart';

/// بيانات تجريبية - تتبدل ببيانات حقيقية من السيرفر لاحقاً.

/// للتجربة فقط: true يفتح كل الدروس بدون شراء.
/// الوضع الطبيعي false: الدروس مقفلة حتى تشتري الدورة.
const demoUnlockAll = false;

/// الطالب الحالي (للعلامة المائية)
const mockUserName = 'سارة بن علي';
const mockUserEmail = 'sara@skillora.dz';

const categories = <Category>[
  Category(
    id: 'programming',
    nameKey: 'catProgramming',
    icon: Icons.code_rounded,
    color: Color(0xFF1E4FA3),
  ),
  Category(
    id: 'design',
    nameKey: 'catDesign',
    icon: Icons.brush_rounded,
    color: Color(0xFF8E5CF7),
  ),
  Category(
    id: 'languages',
    nameKey: 'catLanguages',
    icon: Icons.translate_rounded,
    color: Color(0xFF22A861),
  ),
  Category(
    id: 'marketing',
    nameKey: 'catMarketing',
    icon: Icons.campaign_rounded,
    color: Color(0xFFF58220),
  ),
  Category(
    id: 'medicine',
    nameKey: 'catMedicine',
    icon: Icons.medical_services_rounded,
    color: Color(0xFFE5484D),
  ),
  Category(
    id: 'business',
    nameKey: 'catBusiness',
    icon: Icons.business_center_rounded,
    color: Color(0xFF0F7C8F),
  ),
  Category(
    id: 'beauty',
    nameKey: 'catBeauty',
    icon: Icons.content_cut_rounded,
    color: Color(0xFFD6336C),
  ),
  Category(
    id: 'cooking',
    nameKey: 'catCooking',
    icon: Icons.restaurant_rounded,
    color: Color(0xFFD97706),
  ),
  Category(
    id: 'construction',
    nameKey: 'catConstruction',
    icon: Icons.construction_rounded,
    color: Color(0xFF78716C),
  ),
  Category(
    id: 'electricity',
    nameKey: 'catElectricity',
    icon: Icons.electrical_services_rounded,
    color: Color(0xFFCA8A04),
  ),
  Category(
    id: 'mechanics',
    nameKey: 'catMechanics',
    icon: Icons.car_repair_rounded,
    color: Color(0xFF475569),
  ),
  Category(
    id: 'sewing',
    nameKey: 'catSewing',
    icon: Icons.checkroom_rounded,
    color: Color(0xFFBE185D),
  ),
  Category(
    id: 'crafts',
    nameKey: 'catCrafts',
    icon: Icons.handyman_rounded,
    color: Color(0xFF92400E),
  ),
  Category(
    id: 'agriculture',
    nameKey: 'catAgriculture',
    icon: Icons.agriculture_rounded,
    color: Color(0xFF16A34A),
  ),
  Category(
    id: 'photography',
    nameKey: 'catPhotography',
    icon: Icons.photo_camera_rounded,
    color: Color(0xFF0EA5E9),
  ),
  Category(
    id: 'sports',
    nameKey: 'catSports',
    icon: Icons.fitness_center_rounded,
    color: Color(0xFFDC2626),
  ),
  Category(
    id: 'other',
    nameKey: 'catOther',
    icon: Icons.apps_rounded,
    color: Color(0xFF64748B),
  ),
];

Category categoryById(String id) =>
    categories.firstWhere((c) => c.id == id, orElse: () => categories.first);

/// دورات تجريبية (تُستعمل عند غياب Supabase أو إذا كان الكتالوج فارغاً)
const mockCourses = <Course>[
  Course(
    id: '1',
    title: 'البرمجة بلغة Python',
    teacher: 'أ. أحمد بن سالم',
    categoryId: 'programming',
    rating: 4.9,
    reviews: 12500,
    price: 2500,
    oldPrice: 4000,
    hours: 24,
  ),
  Course(
    id: '2',
    title: 'تصميم الجرافيك باحتراف',
    teacher: 'أ. سارة براهيمي',
    categoryId: 'design',
    rating: 4.8,
    reviews: 8300,
    price: 3000,
    oldPrice: 4500,
    hours: 18,
  ),
  Course(
    id: '3',
    title: 'دورة التسويق الرقمي',
    teacher: 'أ. علي بومرداس',
    categoryId: 'marketing',
    rating: 4.7,
    reviews: 6100,
    price: 2800,
    oldPrice: 4000,
    hours: 16,
  ),
  Course(
    id: '4',
    title: 'الإنجليزية للمحادثة',
    teacher: 'أ. مريم بن عيسى',
    categoryId: 'languages',
    rating: 4.6,
    reviews: 4200,
    price: 1800,
    oldPrice: 2500,
    hours: 20,
  ),
  Course(
    id: '5',
    title: 'الإسعافات الأولية',
    teacher: 'د. ياسين مرابط',
    categoryId: 'medicine',
    rating: 4.8,
    reviews: 3100,
    price: 2000,
    hours: 8,
  ),
  Course(
    id: '6',
    title: 'ريادة الأعمال وإدارة المشاريع',
    teacher: 'أ. كريم حداد',
    categoryId: 'business',
    rating: 4.5,
    reviews: 2700,
    price: 3500,
    oldPrice: 5000,
    hours: 14,
  ),
  Course(
    id: '7',
    title: 'تطوير تطبيقات Flutter',
    teacher: 'أ. أحمد بن سالم',
    categoryId: 'programming',
    rating: 4.9,
    reviews: 5400,
    price: 4000,
    oldPrice: 6000,
    hours: 30,
  ),
  Course(
    id: '8',
    title: 'تصميم واجهات UI/UX',
    teacher: 'أ. سارة براهيمي',
    categoryId: 'design',
    rating: 4.7,
    reviews: 3900,
    price: 3200,
    hours: 15,
  ),
  Course(
    id: '9',
    title: 'الحلاقة الرجالية من الصفر',
    teacher: 'أ. يوسف الحلاق',
    categoryId: 'beauty',
    rating: 4.9,
    reviews: 2100,
    price: 3000,
    oldPrice: 4500,
    hours: 12,
  ),
  Course(
    id: '10',
    title: 'الحلويات التقليدية الجزائرية',
    teacher: 'الشيف أمينة',
    categoryId: 'cooking',
    rating: 4.8,
    reviews: 5200,
    price: 1800,
    hours: 10,
  ),
  Course(
    id: '11',
    title: 'أساسيات البناء والتبليط',
    teacher: 'م. رشيد بوزيد',
    categoryId: 'construction',
    rating: 4.6,
    reviews: 900,
    price: 3500,
    hours: 22,
  ),
  Course(
    id: '12',
    title: 'التمديدات الكهربائية المنزلية',
    teacher: 'أ. نبيل قاسمي',
    categoryId: 'electricity',
    rating: 4.7,
    reviews: 1500,
    price: 2600,
    hours: 14,
  ),
  Course(
    id: '13',
    title: 'صيانة السيارات للمبتدئين',
    teacher: 'أ. فاروق شريف',
    categoryId: 'mechanics',
    rating: 4.5,
    reviews: 1100,
    price: 3000,
    oldPrice: 4000,
    hours: 18,
  ),
  Course(
    id: '14',
    title: 'الخياطة وتفصيل القفطان',
    teacher: 'أ. نادية بلعيد',
    categoryId: 'sewing',
    rating: 4.8,
    reviews: 2400,
    price: 2200,
    hours: 16,
  ),
  Course(
    id: '15',
    title: 'تصوير المنتجات بالهاتف',
    teacher: 'أ. ياسمين عمراني',
    categoryId: 'photography',
    rating: 4.6,
    reviews: 1800,
    price: 1500,
    hours: 6,
  ),
  Course(
    id: '16',
    title: 'الزراعة المحمية والبيوت البلاستيكية',
    teacher: 'م. عبد القادر مسعودي',
    categoryId: 'agriculture',
    rating: 4.4,
    reviews: 700,
    price: 2400,
    hours: 12,
  ),
];

/// الكتالوج الحالي: تجريبي افتراضياً، ويُستبدل ببيانات Supabase بعد تحميلها
List<Course> courses = List<Course>.of(mockCourses);
Map<String, List<Chapter>> _chaptersByCourse = {};

/// دورات اشتراها المستخدم ثم أُلغي نشرها: لا تظهر في القوائم لكن تبقى متاحة له
List<Course> ownedCourses = [];

/// كل الدورات المعروفة (المنشورة + المشتراة غير المنشورة) - لقوائم «دوراتي»
List<Course> get knownCourses => [
      ...courses,
      ...ownedCourses.where((o) => !courses.any((c) => c.id == o.id)),
    ];

void setCatalog(
  List<Course> list,
  Map<String, List<Chapter>> chapters, {
  List<Course> owned = const [],
  Map<String, List<Chapter>> ownedChapters = const {},
}) {
  courses = list;
  ownedCourses = owned;
  _chaptersByCourse = {...chapters, ...ownedChapters};
}

Course courseById(String id) {
  for (final c in courses) {
    if (c.id == id) return c;
  }
  for (final c in ownedCourses) {
    if (c.id == id) return c;
  }
  return courses.first;
}

/// فصول ودروس تجريبية (نفسها لكل الدورات حالياً)
const sampleChapters = <Chapter>[
  Chapter(
    title: 'الفصل الأول: المقدمة',
    lessons: [
      Lesson(
        id: 'l1',
        title: 'مقدمة عامة عن الدورة',
        type: LessonType.video,
        minutes: 8,
        free: true,
      ),
      Lesson(
        id: 'l2',
        title: 'الأدوات المطلوبة',
        type: LessonType.video,
        minutes: 12,
        free: true,
      ),
      Lesson(
        id: 'l3',
        title: 'ملف التمارين الأول',
        type: LessonType.pdf,
      ),
    ],
  ),
  Chapter(
    title: 'الفصل الثاني: الأساسيات',
    lessons: [
      Lesson(
        id: 'l4',
        title: 'الدرس الأول',
        type: LessonType.video,
        minutes: 18,
      ),
      Lesson(
        id: 'l5',
        title: 'الدرس الثاني',
        type: LessonType.video,
        minutes: 22,
      ),
      Lesson(
        id: 'l6',
        title: 'تمارين تطبيقية',
        type: LessonType.pdf,
      ),
    ],
  ),
  Chapter(
    title: 'الفصل الثالث: التطبيق العملي',
    lessons: [
      Lesson(
        id: 'l7',
        title: 'مشروع عملي',
        type: LessonType.video,
        minutes: 35,
      ),
      Lesson(
        id: 'l8',
        title: 'حصة بث مباشر مع الأستاذ',
        type: LessonType.live,
        minutes: 60,
      ),
    ],
  ),
];

List<Chapter> chaptersFor(String courseId) =>
    _chaptersByCourse[courseId] ?? sampleChapters;

/// كل الدروس المعروفة (التجريبية + المحمّلة من السيرفر) - للبحث بالمعرّف
List<Lesson> get allLessons => [
      for (final c in sampleChapters) ...c.lessons,
      for (final chapters in _chaptersByCourse.values)
        for (final c in chapters) ...c.lessons,
    ];

Lesson findLesson(String id) =>
    allLessons.firstWhere((l) => l.id == id, orElse: () => allLessons.first);

/// الدرس مفتوح إذا كان مجانياً أو اشترى الطالب الدورة
bool isUnlocked(Lesson l, {bool purchased = false}) =>
    demoUnlockAll || purchased || l.free;

int totalLessons(String courseId) =>
    chaptersFor(courseId).fold<int>(0, (s, c) => s + c.lessons.length);