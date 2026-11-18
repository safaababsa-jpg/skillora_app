import 'package:flutter/material.dart';
import '../../core/data/mock_data.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/widgets/app_back_button.dart';
import '../../core/widgets/course_widgets.dart';

enum _Sort { best, top }

/// الشاشة 10: نتائج البحث (بحث + تصفية بالتصنيف + ترتيب)
class SearchScreen extends StatefulWidget {
  final String? initialQuery;
  final String? categoryId;
  const SearchScreen({super.key, this.initialQuery, this.categoryId});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _ctrl;
  _Sort _sort = _Sort.best;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialQuery ?? '');
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _ctrl.text.trim().toLowerCase();

    final results = courses.where((c) {
      final inCat =
          widget.categoryId == null || c.categoryId == widget.categoryId;
      final inText = q.isEmpty ||
          c.title.toLowerCase().contains(q) ||
          c.teacher.toLowerCase().contains(q);
      return inCat && inText;
    }).toList()
      ..sort(
        (a, b) => _sort == _Sort.best
            ? b.reviews.compareTo(a.reviews)
            : b.rating.compareTo(a.rating),
      );

    final title = widget.categoryId != null
        ? context.tr(categoryById(widget.categoryId!).nameKey)
        : context.tr('searchResults');

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(fallback: '/home'),
        title: Text(title),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: TextField(
              controller: _ctrl,
              autofocus: widget.categoryId == null,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.tr('searchHint'),
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _ctrl.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => setState(_ctrl.clear),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: Text(context.tr('bestSellers')),
                  selected: _sort == _Sort.best,
                  onSelected: (_) => setState(() => _sort = _Sort.best),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: Text(context.tr('topRated')),
                  selected: _sort == _Sort.top,
                  onSelected: (_) => setState(() => _sort = _Sort.top),
                ),
              ],
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off_rounded,
                            size: 64, color: context.subText),
                        const SizedBox(height: 12),
                        Text(
                          context.tr('noResults'),
                          style: TextStyle(color: context.subText),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => CourseTile(course: results[i]),
                  ),
          ),
        ],
      ),
    );
  }
}