import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/providers/teacher_provider.dart';
import '../../core/repositories/catalog_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

class _LessonDraft {
  final title = TextEditingController();
  LessonType type = LessonType.video;
}

class _ChapterDraft {
  final title = TextEditingController();
  final lessons = <_LessonDraft>[_LessonDraft()];
}

/// الشاشة 27: إنشاء دورة (غلاف، عنوان، وصف، تصنيف، سعر، فصول ودروس، نشر)
class CreateCourseScreen extends ConsumerStatefulWidget {
  const CreateCourseScreen({super.key});

  @override
  ConsumerState<CreateCourseScreen> createState() => _CreateCourseScreenState();
}

class _CreateCourseScreenState extends ConsumerState<CreateCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  final _chapters = <_ChapterDraft>[_ChapterDraft()];
  String _categoryId = categories.first.id;
  bool _hasCover = false; // محاكاة: رفع الصورة الحقيقي مع الباكند
  bool _busy = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    for (final c in _chapters) {
      c.title.dispose();
      for (final l in c.lessons) {
        l.title.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _submit(bool publish) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    if (!_formKey.currentState!.validate()) return;

    if (publish) {
      final ok = _chapters.isNotEmpty &&
          _chapters.every(
            (c) =>
                c.title.text.trim().isNotEmpty &&
                c.lessons.isNotEmpty &&
                c.lessons.every((l) => l.title.text.trim().isNotEmpty),
          );
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text(context.tr('tNeedLesson'))),
        );
        return;
      }
    }

    final repo = ref.read(catalogRepositoryProvider);
    if (repo.isConfigured) {
      // الفصول والدروس (نتجاهل الفارغ في المسودات)
      final chapters = <Map<String, dynamic>>[];
      var lessonsCount = 0;
      for (final c in _chapters) {
        final title = c.title.text.trim();
        if (title.isEmpty) continue;
        final lessons = <Map<String, dynamic>>[];
        for (final l in c.lessons) {
          final lt = l.title.text.trim();
          if (lt.isEmpty) continue;
          // مدة افتراضية حتى مرحلة رفع الفيديو الحقيقي
          lessons.add({'title': lt, 'type': l.type.name, 'minutes': 10});
        }
        lessonsCount += lessons.length;
        chapters.add({'title': title, 'lessons': lessons});
      }

      setState(() => _busy = true);
      final ok = await repo.createCourse(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        categoryId: _categoryId,
        price: int.tryParse(_price.text.trim()) ?? 0,
        hours: lessonsCount * 10 > 60 ? (lessonsCount * 10 / 60).ceil() : 1,
        publish: publish,
        chapters: chapters,
      );
      if (!mounted) return;
      setState(() => _busy = false);

      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text(context.tr('errGeneric'))),
        );
        return;
      }
      await ref.read(teacherCoursesProvider.notifier).refreshFromServer();
      await CatalogRepository.loadCatalog();
      if (!mounted) return;
    } else {
      ref.read(teacherCoursesProvider.notifier).add(
            TeacherCourse(
              id: 'tc${DateTime.now().millisecondsSinceEpoch}',
              title: _title.text.trim(),
              categoryId: _categoryId,
              price: int.tryParse(_price.text.trim()) ?? 0,
              students: 0,
              published: publish,
            ),
          );
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(context.tr(publish ? 'tPublishedOk' : 'tSavedDraft')),
      ),
    );
    context.go('/teacher/courses');
  }

  @override
  Widget build(BuildContext context) {
    final cat = categoryById(_categoryId);

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/teacher/courses'),
        title: Text(context.tr('tCreateCourse')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _Label(context.tr('tCover')),
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _hasCover = !_hasCover),
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  gradient: _hasCover
                      ? LinearGradient(
                          colors: [
                            cat.color,
                            Color.lerp(cat.color, Colors.black, 0.35)!,
                          ],
                        )
                      : null,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _hasCover ? Colors.transparent : context.borderColor,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _hasCover
                            ? Icons.check_circle_rounded
                            : Icons.add_photo_alternate_outlined,
                        size: 40,
                        color: _hasCover ? Colors.white : context.subText,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        context.tr(_hasCover ? 'tCoverDone' : 'tCoverAdd'),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _hasCover ? Colors.white : context.subText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _Label(context.tr('tCourseTitle')),
            TextFormField(
              controller: _title,
              textInputAction: TextInputAction.next,
              validator: Validators.required(context),
            ),
            _Label(context.tr('tCourseDesc')),
            TextFormField(
              controller: _desc,
              maxLines: 4,
              validator: Validators.required(context),
            ),
            _Label(context.tr('tCategory')),
            DropdownButtonFormField<String>(
              value: _categoryId,
              items: [
                for (final c in categories)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(context.tr(c.nameKey)),
                  ),
              ],
              onChanged: (v) => setState(() => _categoryId = v ?? _categoryId),
            ),
            _Label(context.tr('tPriceDa')),
            TextFormField(
              controller: _price,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: Validators.required(context),
            ),
            _Label(context.tr('tContent')),
            for (var i = 0; i < _chapters.length; i++) ...[
              _chapterCard(i),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: () => setState(() => _chapters.add(_ChapterDraft())),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('tAddChapter')),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _busy ? null : () => _submit(true),
              child: Text(context.tr('tPublish')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy ? null : () => _submit(false),
              child: Text(context.tr('tSaveDraft')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chapterCard(int index) {
    final ch = _chapters[index];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.tr('tChapterN').replaceAll('{n}', '${index + 1}'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              if (_chapters.length > 1)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error),
                  onPressed: () => setState(() => _chapters.removeAt(index)),
                ),
            ],
          ),
          TextFormField(
            controller: ch.title,
            decoration: InputDecoration(hintText: context.tr('tChapterName')),
          ),
          const SizedBox(height: 10),
          for (var j = 0; j < ch.lessons.length; j++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: ch.lessons[j].title,
                      decoration: InputDecoration(
                        hintText: context.tr('tLessonName'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<LessonType>(
                      value: ch.lessons[j].type,
                      items: [
                        DropdownMenuItem(
                          value: LessonType.video,
                          child: Text(context.tr('tTypeVideo')),
                        ),
                        DropdownMenuItem(
                          value: LessonType.pdf,
                          child: Text(context.tr('tTypePdf')),
                        ),
                        DropdownMenuItem(
                          value: LessonType.live,
                          child: Text(context.tr('tTypeLive')),
                        ),
                      ],
                      onChanged: (v) => setState(
                        () => ch.lessons[j].type = v ?? ch.lessons[j].type,
                      ),
                    ),
                  ),
                  if (ch.lessons.length > 1)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () =>
                          setState(() => ch.lessons.removeAt(j)),
                    ),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () => setState(() => ch.lessons.add(_LessonDraft())),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(context.tr('tAddLesson')),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
      ),
    );
  }
}