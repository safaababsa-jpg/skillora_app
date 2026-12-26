import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/models/course.dart';
import '../../core/providers/teacher_provider.dart';
import '../../core/repositories/catalog_repository.dart';
import '../../core/repositories/content_repository.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/button_spinner.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';

/// تعديل بيانات الدورة: الغلاف والعنوان والوصف والتصنيف والسعر
class EditCourseScreen extends ConsumerStatefulWidget {
  final String courseId;
  const EditCourseScreen({super.key, required this.courseId});

  @override
  ConsumerState<EditCourseScreen> createState() => _EditCourseScreenState();
}

class _EditCourseScreenState extends ConsumerState<EditCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _price = TextEditingController();
  String _categoryId = categories.first.id;

  String? _coverUrl; // الغلاف الحالي (من السيرفر)
  Uint8List? _newCover; // غلاف جديد لم يُرفع بعد
  String _newExt = 'jpg';

  bool _loading = true;
  bool _notFound = false;
  bool _saving = false;

  bool get _remote => ref.read(catalogRepositoryProvider).isConfigured;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_remote) {
      final data =
          await ref.read(catalogRepositoryProvider).fetchForEdit(widget.courseId);
      if (!mounted) return;
      if (data == null) {
        setState(() {
          _loading = false;
          _notFound = true;
        });
        return;
      }
      _title.text = data.title;
      _desc.text = data.description;
      _price.text = '${data.price}';
      _coverUrl = data.coverUrl;
      if (categories.any((c) => c.id == data.categoryId)) {
        _categoryId = data.categoryId;
      }
    } else {
      // الوضع التجريبي: الدورة من القائمة المحلية
      final list = ref.read(teacherCoursesProvider);
      final i = list.indexWhere((c) => c.id == widget.courseId);
      if (i < 0) {
        setState(() {
          _loading = false;
          _notFound = true;
        });
        return;
      }
      _title.text = list[i].title;
      _price.text = '${list[i].price}';
      if (categories.any((c) => c.id == list[i].categoryId)) {
        _categoryId = list[i].categoryId;
      }
    }
    setState(() => _loading = false);
  }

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
      _newCover = bytes;
      _newExt = ext;
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final errText = context.tr('errGeneric');
    final okText = context.tr('tChangesSaved');
    final title = _title.text.trim();
    final price = int.tryParse(_price.text.trim()) ?? 0;

    if (_remote) {
      setState(() => _saving = true);

      // رفع الغلاف الجديد أولاً (إن اختاره الأستاذ)
      String? newUrl;
      if (_newCover != null) {
        newUrl = await ref
            .read(storageRepositoryProvider)
            .uploadCover(bytes: _newCover!, ext: _newExt);
        if (!mounted) return;
        if (newUrl == null) {
          setState(() => _saving = false);
          messenger.showSnackBar(SnackBar(content: Text(errText)));
          return;
        }
      }

      final ok = await ref.read(catalogRepositoryProvider).updateCourse(
            id: widget.courseId,
            title: title,
            description: _desc.text.trim(),
            categoryId: _categoryId,
            price: price,
            coverUrl: newUrl,
          );
      if (!mounted) return;
      if (!ok) {
        setState(() => _saving = false);
        messenger.showSnackBar(SnackBar(content: Text(errText)));
        return;
      }

      // حذف الغلاف القديم (لا يهم إن فشل)
      if (newUrl != null && _coverUrl != null) {
        await ref.read(storageRepositoryProvider).deleteCoverByUrl(_coverUrl!);
      }
      await ref.read(teacherCoursesProvider.notifier).refreshFromServer();
      await CatalogRepository.loadCatalog();
      if (!mounted) return;
    } else {
      ref.read(teacherCoursesProvider.notifier).updateLocal(
            widget.courseId,
            title: title,
            categoryId: _categoryId,
            price: price,
          );
    }

    messenger.showSnackBar(SnackBar(content: Text(okText)));
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/teacher/courses');
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    final messenger = ScaffoldMessenger.of(context);
    final err = context.tr('errGeneric');
    final hasBuyersMsg = context.tr('tCourseHasBuyers');
    final okMsg = context.tr('tCourseDeleted');

    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        content: Text(
          context
              .tr('tDeleteCourseQ')
              .replaceAll('{n}', _title.text.trim()),
        ),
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
    if (yes != true || !mounted) return;

    setState(() => _saving = true);
    if (_remote) {
      final catalog = ref.read(catalogRepositoryProvider);

      // الدورة التي لها مشتركون لا تُحذف
      final buyers = await catalog.hasBuyers(widget.courseId);
      if (!mounted) return;
      if (buyers != false) {
        setState(() => _saving = false);
        messenger.showSnackBar(
          SnackBar(content: Text(buyers == true ? hasBuyersMsg : err)),
        );
        return;
      }

      // نجمع مسارات الملفات قبل الحذف لننظّفها بعده
      final content =
          await ref.read(contentRepositoryProvider).fetchContent(widget.courseId);
      final ok = await catalog.deleteCourse(widget.courseId);
      if (!mounted) return;
      if (!ok) {
        setState(() => _saving = false);
        messenger.showSnackBar(SnackBar(content: Text(err)));
        return;
      }

      final storage = ref.read(storageRepositoryProvider);
      if (_coverUrl != null) await storage.deleteCoverByUrl(_coverUrl!);
      for (final ch in content ?? const <ContentChapter>[]) {
        for (final l in ch.lessons) {
          if (l.filePath != null) {
            await storage.deleteLessonFile(
              l.filePath!,
              video: l.type == LessonType.video,
            );
          }
        }
      }
      await ref.read(teacherCoursesProvider.notifier).refreshFromServer();
      await CatalogRepository.loadCatalog();
      if (!mounted) return;
    } else {
      ref.read(teacherCoursesProvider.notifier).removeLocal(widget.courseId);
    }

    messenger.showSnackBar(SnackBar(content: Text(okMsg)));
    context.go('/teacher/courses');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/teacher/courses'),
        title: Text(context.tr('tEditCourse')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _notFound
              ? Center(
                  child: Text(
                    context.tr('tCourseNotFound'),
                    style: TextStyle(color: context.subText),
                  ),
                )
              : _form(context),
    );
  }

  Widget _form(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          _Label(context.tr('tCover')),
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _saving ? null : _pickCover,
            child: Container(
              height: 150,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (_newCover != null || _coverUrl != null)
                      ? Colors.transparent
                      : context.borderColor,
                  width: 1.5,
                ),
              ),
              child: _coverPreview(context),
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
            // الوصف غير محفوظ في الوضع التجريبي، فلا نشترطه هناك
            validator: _remote ? Validators.required(context) : null,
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
          if (_remote) ...[
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => context.push('/teacher/content/${widget.courseId}'),
              icon: const Icon(Icons.video_library_outlined),
              label: Text(context.tr('tManageContent')),
            ),
          ],
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const ButtonSpinner()
                : Text(context.tr('tSaveChanges')),
          ),
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _saving ? null : _delete,
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            label: Text(context.tr('tDeleteCourse')),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
          ),
        ],
      ),
    );
  }

  Widget _coverPreview(BuildContext context) {
    final edit = const Positioned(
      top: 8,
      right: 8,
      child: CircleAvatar(
        radius: 16,
        backgroundColor: Colors.black54,
        child: Icon(Icons.edit_rounded, size: 16, color: Colors.white),
      ),
    );

    if (_newCover != null) {
      return Stack(
        fit: StackFit.expand,
        children: [Image.memory(_newCover!, fit: BoxFit.cover), edit],
      );
    }
    if (_coverUrl != null && _coverUrl!.isNotEmpty) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            _coverUrl!,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(color: AppColors.primary),
          ),
          edit,
        ],
      );
    }
    return Center(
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