/// بيانات الأستاذ التجريبية - تتبدل ببيانات السيرفر لاحقاً.

/// نسبة المنصة من كل عملية بيع (قابلة للتعديل)
const platformSharePercent = 20;

/// الحد الأدنى لطلب السحب (دج)
const minPayout = 5000;

/// إجمالي المبيعات منذ البداية (دج)
const totalGrossSales = 412500;

/// مبيعات آخر 30 يوماً (دج، قبل اقتطاع نسبة المنصة)
const earningsLast30 = <int>[
  4200, 3100, 5600, 2800, 0, 7400, 6200, 3900, 4800, 5200,
  8100, 3600, 2500, 4400, 6900, 7700, 5300, 3200, 4100, 9200,
  6100, 3800, 2900, 5100, 7000, 8800, 4600, 3300, 5900, 6400,
];

int get teacherNetTotal => totalGrossSales * (100 - platformSharePercent) ~/ 100;

int get earnings30Net =>
    earningsLast30.fold<int>(0, (a, b) => a + b) *
    (100 - platformSharePercent) ~/
    100;

/// 1500000 -> 1,500,000
String formatAmount(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );

class TeacherCourse {
  final String id;
  final String title;
  final String categoryId;
  final int price;
  final int students;
  final bool published;
  final String? coverUrl; // من السيرفر فقط

  const TeacherCourse({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.price,
    required this.students,
    required this.published,
    this.coverUrl,
  });

  TeacherCourse copyWith({
    bool? published,
    String? title,
    String? categoryId,
    int? price,
  }) =>
      TeacherCourse(
        id: id,
        title: title ?? this.title,
        categoryId: categoryId ?? this.categoryId,
        price: price ?? this.price,
        students: students,
        published: published ?? this.published,
        coverUrl: coverUrl,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        't': title,
        'c': categoryId,
        'p': price,
        's': students,
        'pub': published,
      };

  factory TeacherCourse.fromJson(Map<String, dynamic> m) => TeacherCourse(
        id: m['id'] as String,
        title: m['t'] as String,
        categoryId: m['c'] as String,
        price: (m['p'] as num).toInt(),
        students: (m['s'] as num).toInt(),
        published: m['pub'] as bool,
      );
}

class StudentRow {
  final String name;
  final String courseId;
  final int progress; // 0..100
  final int daysAgo;
  final String? courseTitle; // من السيرفر (وإلا يُؤخذ من الكتالوج)

  const StudentRow(
    this.name,
    this.courseId,
    this.progress,
    this.daysAgo, {
    this.courseTitle,
  });
}

const mockStudents = <StudentRow>[
  StudentRow('ياسمين بوزيد', '1', 92, 40),
  StudentRow('كريم مرابط', '1', 64, 21),
  StudentRow('سارة حداد', '2', 35, 9),
  StudentRow('أمين شريف', '1', 12, 2),
  StudentRow('ليلى بن عمر', '3', 78, 33),
  StudentRow('رياض قاسمي', '2', 55, 15),
  StudentRow('نور الهدى مزياني', '3', 100, 60),
  StudentRow('وليد زيتوني', '1', 48, 12),
  StudentRow('إيمان خليفي', '2', 21, 5),
  StudentRow('سفيان بلعيد', '3', 6, 1),
  StudentRow('مريم عباس', '1', 83, 28),
  StudentRow('بلال سعدي', '2', 70, 19),
];

class Payout {
  final String id;
  final int amount;
  final int createdMs;
  final bool paid;
  final bool rejected; // من السيرفر فقط

  const Payout({
    required this.id,
    required this.amount,
    required this.createdMs,
    required this.paid,
    this.rejected = false,
  });

  Map<String, dynamic> toJson() =>
      {'id': id, 'a': amount, 'ms': createdMs, 'paid': paid};

  factory Payout.fromJson(Map<String, dynamic> m) => Payout(
        id: m['id'] as String,
        amount: (m['a'] as num).toInt(),
        createdMs: (m['ms'] as num).toInt(),
        paid: m['paid'] as bool,
      );
}