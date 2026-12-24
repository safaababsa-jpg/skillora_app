import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/repositories/catalog_repository.dart';
import '../../core/repositories/content_repository.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';

/// إدارة فصول ودروس دورة موجودة: إضافة وتعديل وحذف واستبدال الملفات
class ManageContentScreen extends ConsumerStatefulWidget {
  final String courseId;
  const ManageContentScreen({super.key, required this.courseId});

  @override
  ConsumerState<ManageContentScreen> createState() =>
      _ManageContentScreenState();
}

class _ManageContentScreenState extends ConsumerState<ManageContentScreen> {
  List<ContentChapter>? _chapters;
  bool _loading = true;
  bool _busy = false;

  ContentRepository get _repo => ref.read(contentRepositoryProvider);
  StorageRepository get _storage => ref.read(storageRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final data = await _repo.fetchContent(widget.courseId);
    if (!mounted) return;
    setState(() {
      if (data != null) _chapters = data;
      _loading = false;
    });
  }

  /// ينفّذ عملية، ثم يحدّث القائمة والكتالوج. يعرض خطأً إن فشلت.
  Future<void> _run(Future<bool> Function() action) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = context.tr('errGeneric');
    setState(() => _busy = true);
    final ok = await action();
    if (!mounted) return;
    if (!ok) {
      setState(() => _busy = false);
      messenger.showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    await _load();
    await CatalogRepository.loadCatalog();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<String?> _upload(_LessonForm f) {
    return f.type == LessonType.video
        ? _storage.uploadLessonVideo(
            bytes: f.bytes!,
            ext: (f.fileName ?? 'mp4').split('.').last,
          )
        : _storage.uploadLessonPdf(bytes: f.bytes!);
  }

  // ---------- الفصول ----------

  Future<void> _addChapter() async {
    final title = await _askText(context.tr('tAddChapter'), '');
    if (title == null) return;
    final chapters = _chapters ?? const <ContentChapter>[];
    final next = chapters.isEmpty
        ? 1
        : chapters.map((c) => c.position).reduce((a, b) => a > b ? a : b) + 1;
    await _run(() => _repo.addChapter(widget.courseId, title, next));
  }

  Future<void> _renameChapter(ContentChapter ch) async {
    final title = await _askText(context.tr('tRenameChapter'), ch.title);
    if (title == null || title == ch.title) return;
    await _run(() => _repo.renameChapter(ch.id, title));
  }

  Future<void> _deleteChapter(ContentChapter ch) async {
    final yes = await _confirm(
      context.tr('tDeleteChapterQ').replaceAll('{n}', ch.title),
    );
    if (!yes) return;
    await _run(() async {
      final ok = await _repo.deleteChapter(ch.id);
      if (ok) {
        for (final l in ch.lessons) {
          if (l.filePath != null) {
            await _storage.deleteLessonFile(
              l.filePath!,
              video: l.type == LessonType.video,
            );
          }
        }
      }
      return ok;
    });
  }

  // ---------- الدروس ----------

  Future<void> _addLesson(ContentChapter ch) async {
    final form = await _openSheet(null);
    if (form == null) return;
    final next = ch.lessons.isEmpty
        ? 1
        : ch.lessons.map((l) => l.position).reduce((a, b) => a > b ? a : b) + 1;
    await _run(() async {
      String? path;
      if (form.bytes != null) {
        path = await _upload(form);
        if (path == null) return false;
      }
      final ok = await _repo.addLesson(
        courseId: widget.courseId,
        chapterId: ch.id,
        title: form.title,
        type: form.type,
        free: form.free,
        position: next,
        filePath: path,
      );
      if (!ok && path != null) {
        await _storage.deleteLessonFile(
          path,
          video: form.type == LessonType.video,
        );
      }
      return ok;
    });
  }

  Future<void> _editLesson(ContentLesson l) async {
    final form = await _openSheet(l);
    if (form == null) return;
    await _run(() async {
      String? newPath;
      if (form.bytes != null) {
        newPath = await _upload(form);
        if (newPath == null) return false;
      }
      final ok = await _repo.updateLesson(
        id: l.id,
        title: form.title,
        free: form.free,
        filePath: newPath,
      );
      if (ok && newPath != null && l.filePath != null) {
        await _storage.deleteLessonFile(
          l.filePath!,
          video: l.type == LessonType.video,
        );
      }
      if (!ok && newPath != null) {
        await _storage.deleteLessonFile(
          newPath,
          video: l.type == LessonType.video,
        );
      }
      return ok;
    });
  }

  Future<void> _deleteLesson(ContentLesson l) async {
    final yes = await _confirm(
      context.tr('tDeleteLessonQ').replaceAll('{n}', l.title),
    );
    if (!yes) return;
    await _run(() async {
      final ok = await _repo.deleteLesson(l.id);
      if (ok && l.filePath != null) {
        await _storage.deleteLessonFile(
          l.filePath!,
          video: l.type == LessonType.video,
        );
      }
      return ok;
    });
  }

  // ---------- نوافذ الحوار ----------

  Future<String?> _askText(String title, String initial) {
    final ctrl = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: context.tr('tChapterName')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () {
              final t = ctrl.text.trim();
              Navigator.pop(dialogCtx, t.isEmpty ? null : t);
            },
            child: Text(context.tr('tSave')),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirm(String message) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(context.tr('tDelete')),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<_LessonForm?> _openSheet(ContentLesson? existing) {
    return showModalBottomSheet<_LessonForm>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _LessonSheet(existing: existing),
    );
  }

  // ---------- الواجهة ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: AppBackButton(fallback: '/teacher/edit/${widget.courseId}'),
        title: Text(context.tr('tManageContent')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      floatingActionButton: _loading
          ? null
          : FloatingActionButton.extended(
              onPressed: _busy ? null : _addChapter,
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('tAddChapter')),
            ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(minHeight: 3),
          Expanded(child: _body(context)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final chapters = _chapters;
    if (chapters == null) {
      return Center(
        child: Text(
          context.tr('errGeneric'),
          style: TextStyle(color: context.subText),
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: chapters.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: 360,
                  child: EmptyState(
                    icon: Icons.video_library_outlined,
                    text: context.tr('tNoContent'),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
              itemCount: chapters.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (_, i) => _chapterCard(context, chapters[i]),
            ),
    );
  }

  Widget _chapterCard(BuildContext context, ContentChapter ch) {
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
                  ch.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: context.tr('tRenameChapter'),
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: _busy ? null : () => _renameChapter(ch),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: context.tr('tDelete'),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: AppColors.error,
                ),
                onPressed: _busy ? null : () => _deleteChapter(ch),
              ),
            ],
          ),
          for (final l in ch.lessons) _lessonRow(context, l),
          TextButton.icon(
            onPressed: _busy ? null : () => _addLesson(ch),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text(context.tr('tAddLesson')),
          ),
        ],
      ),
    );
  }

  Widget _lessonRow(BuildContext context, ContentLesson l) {
    final icon = switch (l.type) {
      LessonType.video => Icons.play_circle_outline_rounded,
      LessonType.pdf => Icons.picture_as_pdf_outlined,
      LessonType.live => Icons.sensors_rounded,
    };
    final needsFile = l.type != LessonType.live;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 22, color: context.subText),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              l.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13.5),
            ),
          ),
          if (l.free)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Icon(
                Icons.lock_open_rounded,
                size: 16,
                color: AppColors.success,
              ),
            ),
          if (needsFile)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 4),
              child: Icon(
                l.filePath != null
                    ? Icons.check_circle_rounded
                    : Icons.warning_amber_rounded,
                size: 16,
                color: l.filePath != null
                    ? AppColors.success
                    : AppColors.warning,
              ),
            ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_outlined, size: 19),
            onPressed: _busy ? null : () => _editLesson(l),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: AppColors.error,
            ),
            onPressed: _busy ? null : () => _deleteLesson(l),
          ),
        ],
      ),
    );
  }
}

/// ما يختاره الأستاذ في نافذة الدرس
class _LessonForm {
  final String title;
  final LessonType type;
  final bool free;
  final Uint8List? bytes; // ملف جديد (يُرفع عند الحفظ)
  final String? fileName;

  const _LessonForm({
    required this.title,
    required this.type,
    required this.free,
    this.bytes,
    this.fileName,
  });
}

class _LessonSheet extends StatefulWidget {
  final ContentLesson? existing;
  const _LessonSheet({this.existing});

  @override
  State<_LessonSheet> createState() => _LessonSheetState();
}

class _LessonSheetState extends State<_LessonSheet> {
  final _title = TextEditingController();
  late LessonType _type;
  bool _free = false;
  Uint8List? _bytes;
  String? _fileName;
  String? _error;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _type = e?.type ?? LessonType.video;
    _title.text = e?.title ?? '';
    _free = e?.free ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final isVideo = _type == LessonType.video;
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
      setState(() => _error = tooBig);
      return;
    }
    setState(() {
      _bytes = bytes;
      _fileName = file.name;
      _error = null;
    });
  }

  void _submit() {
    final titleError = Validators.required(context)(_title.text);
    if (titleError != null) {
      setState(() => _error = titleError);
      return;
    }
    // درس PDF جديد يتطلب ملفاً (الفيديو يمكن إضافته لاحقاً)
    if (!_isEdit && _type == LessonType.pdf && _bytes == null) {
      setState(() => _error = context.tr('tFileRequired'));
      return;
    }
    Navigator.pop(
      context,
      _LessonForm(
        title: _title.text.trim(),
        type: _type,
        free: _free,
        bytes: _bytes,
        fileName: _fileName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasOldFile = widget.existing?.filePath != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        4,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr(_isEdit ? 'tEditLesson' : 'tAddLesson'),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _title,
              decoration: InputDecoration(hintText: context.tr('tLessonName')),
            ),
            const SizedBox(height: 12),
            if (!_isEdit)
              DropdownButtonFormField<LessonType>(
                value: _type,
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
                  if (v != null && v != _type) {
                    _type = v;
                    _bytes = null;
                    _fileName = null;
                  }
                }),
              ),
            if (_type != LessonType.live) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _pick,
                icon: Icon(
                  _bytes != null
                      ? Icons.check_circle_rounded
                      : Icons.attach_file_rounded,
                  color: _bytes != null ? AppColors.success : null,
                ),
                label: Text(
                  _fileName ??
                      context.tr(
                        hasOldFile
                            ? 'tReplaceFile'
                            : (_type == LessonType.video
                                ? 'videoPick'
                                : 'pdfPick'),
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _free,
              onChanged: (v) => setState(() => _free = v),
              title: Text(context.tr('tFreePreview')),
            ),
            if (_error != null) ...[
              const SizedBox(height: 4),
              Text(_error!, style: const TextStyle(color: AppColors.error)),
            ],
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _submit,
              child: Text(context.tr('tSave')),
            ),
          ],
        ),
      ),
    );
  }
}