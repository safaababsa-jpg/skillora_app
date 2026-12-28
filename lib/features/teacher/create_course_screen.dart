import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/providers/teacher_provider.dart';
import '../../core/repositories/catalog_repository.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/repositories/verification_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

class _LessonDraft {
  final title = TextEditingController();
  LessonType type = LessonType.video;
  Uint8List? fileBytes; // ملف PDF أو فيديو مختار (يُرفع عند الحفظ مع Supabase)
  String? fileName;
}

/// ملف درس (PDF أو فيديو) ينتظر الرفع قبل إنشاء الدورة
class _FileJob {
  final Map<String, dynamic> lesson;
  final _LessonDraft draft;
  _FileJob(this.lesson, this.draft);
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
  Uint8List? _coverBytes; // الصورة المختارة (تُرفع عند الحفظ مع Supabase)
  String _coverExt = 'jpg';
  bool _busy = false;

  Future<void> _pickCover() async {
    final messenger = ScaffoldMessenger.of(context);
    final tooBig = context.tr('coverTooBig');
    final badType = context.tr('coverBadType');

    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final ext = file.name.contains('.')
        ? file.name.split('.').last.toLowerCase()
        : 'jpg';
    if (!StorageRepository.coverExtensions.contains(ext)) {
      messenger.showSnackBar(SnackBar(content: Text(badType)));
      return;
    }
    if (bytes.length > StorageRepository.maxCoverBytes) {
      messenger.showSnackBar(SnackBar(content: Text(tooBig)));
      return;
    }
    setState(() {
      _coverBytes = bytes;
      _coverExt = ext;
    });
  }

  Future<void> _pickFile(_LessonDraft draft) async {
    final messenger = ScaffoldMessenger.of(context);
    final isVideo = draft.type == LessonType.video;
    final tooBig = context.tr(isVideo ? 'videoTooBig' : 'pdfTooBig');

    final group = isVideo
        ? XTypeGroup(
            label: 'Video',
            extensions: const ['mp4', 'webm'],
            mimeTypes: const ['video/mp4', 'video/webm'],
            uniformTypeIdentifiers: const ['public.mpeg-4', 'org.webmproject.webm'],
          )
        : XTypeGroup(
            label: 'PDF',
            extensions: const ['pdf'],
            mimeTypes: const ['application/pdf'],
            uniformTypeIdentifiers: const ['com.adobe.pdf'],
          );
    final file = await openFile(acceptedTypeGroups: [group]);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final limit =
        isVideo ? StorageRepository.maxVideoBytes : StorageRepository.maxPdfBytes;
    if (bytes.length > limit) {
      messenger.showSnackBar(SnackBar(content: Text(tooBig)));
      return;
    }
    setState(() {
      draft.fileBytes = bytes;
      draft.fileName = file.name;
    });
  }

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
      // النشر للموثَّقين فقط (والسيرفر يفحص أيضاً)
      if (publish) {
        setState(() => _busy = true);
        final info =
            await ref.read(verificationRepositoryProvider).fetchMine();
        if (!mounted) return;
        setState(() => _busy = false);
        if (info?.status != 'approved') {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                context.tr(info == null ? 'errGeneric' : 'tNeedVerification'),
              ),
            ),
          );
          return;
        }
      }

      // الفصول والدروس (نتجاهل الفارغ في المسودات)
      final chapters = <Map<String, dynamic>>[];
      final fileJobs = <_FileJob>[];
      var lessonsCount = 0;
      for (final c in _chapters) {
        final title = c.title.text.trim();
        if (title.isEmpty) continue;
        final lessons = <Map<String, dynamic>>[];
        for (final l in c.lessons) {
          final lt = l.title.text.trim();
          if (lt.isEmpty) continue;
          // النشر يتطلب ملف PDF لكل درس من نوع PDF
          if (publish && l.type == LessonType.pdf && l.fileBytes == null) {
            messenger.showSnackBar(
              SnackBar(content: Text(context.tr('pdfRequired'))),
            );
            return;
          }
          // مدة افتراضية حتى مرحلة رفع الفيديو الحقيقي
          final lessonMap = <String, dynamic>{
            'title': lt,
            'type': l.type.name,
            'minutes': 10,
          };
          lessons.add(lessonMap);
          if (l.type != LessonType.live && l.fileBytes != null) {
            fileJobs.add(_FileJob(lessonMap, l));
          }
        }
        lessonsCount += lessons.length;
        chapters.add({'title': title, 'lessons': lessons});
      }

      setState(() => _busy = true);

      // رفع الغلاف أولاً (إن اختاره الأستاذ)
      String? coverUrl;
      if (_coverBytes != null) {
        coverUrl = await ref
            .read(storageRepositoryProvider)
            .uploadCover(bytes: _coverBytes!, ext: _coverExt);
        if (!mounted) return;
        if (coverUrl == null) {
          setState(() => _busy = false);
          messenger.showSnackBar(
            SnackBar(content: Text(context.tr('errGeneric'))),
          );
          return;
        }
      }

      // رفع ملفات الدروس (PDF والفيديو) إلى المخزن الخاص
      for (final job in fileJobs) {
        final storage = ref.read(storageRepositoryProvider);
        final bytes = job.draft.fileBytes!;
        final path = job.draft.type == LessonType.video
            ? await storage.uploadLessonVideo(
                bytes: bytes,
                ext: (job.draft.fileName ?? 'mp4').split('.').last,
              )
            : await storage.uploadLessonPdf(bytes: bytes);
        if (!mounted) return;
        if (path == null) {
          setState(() => _busy = false);
          messenger.showSnackBar(
            SnackBar(content: Text(context.tr('errGeneric'))),
          );
          return;
        }
        job.lesson['file_path'] = path;
      }

      final ok = await repo.createCourse(
        title: _title.text.trim(),
        description: _desc.text.trim(),
        categoryId: _categoryId,
        price: int.tryParse(_price.text.trim()) ?? 0,
        hours: lessonsCount * 10 > 60 ? (lessonsCount * 10 / 60).ceil() : 1,
        publish: publish,
        chapters: chapters,
        coverUrl: coverUrl,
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
              onTap: _busy ? null : _pickCover,
              child: Container(
                height: 150,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _coverBytes != null
                        ? Colors.transparent
                        : context.borderColor,
                    width: 1.5,
                  ),
                ),
                child: _coverBytes != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.memory(_coverBytes!, fit: BoxFit.cover),
                          const Positioned(
                            top: 8,
                            right: 8,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.black54,
                              child: Icon(
                                Icons.edit_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 40,
                              color: context.subText,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              context.tr('tCoverAdd'),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: context.subText,
                              ),
                            ),
                          ],
                        ),
                      ),
              )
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
                      onChanged: (v) => setState(() {
                        final lesson = ch.lessons[j];
                        if (v != null && v != lesson.type) {
                          lesson.type = v;
                          // الملف المختار يخص النوع السابق
                          lesson.fileBytes = null;
                          lesson.fileName = null;
                        }
                      }),
                    ),
                  ),
                  if (ch.lessons[j].type != LessonType.live)
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: ch.lessons[j].fileName ??
                          context.tr(
                            ch.lessons[j].type == LessonType.video
                                ? 'videoPick'
                                : 'pdfPick',
                          ),
                      icon: Icon(
                        ch.lessons[j].fileBytes != null
                            ? Icons.check_circle_rounded
                            : Icons.attach_file_rounded,
                        size: 22,
                        color: ch.lessons[j].fileBytes != null
                            ? AppColors.success
                            : null,
                      ),
                      onPressed: () => _pickFile(ch.lessons[j]),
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