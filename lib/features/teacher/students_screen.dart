import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_colors.dart';
import '../../core/data/mock_data.dart';
import '../../core/data/mock_teacher.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/providers/teacher_stats_provider.dart';
import '../../core/widgets/course_widgets.dart';
import '../../core/widgets/settings_buttons.dart';
import '../../core/widgets/state_widgets.dart';

/// الشاشة 28: إدارة الطلاب (بحث + تصفية حسب الدورة)
class StudentsScreen extends ConsumerStatefulWidget {
  const StudentsScreen({super.key});

  @override
  ConsumerState<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends ConsumerState<StudentsScreen> {
  final _search = TextEditingController();
  String? _courseId; // null = كل الدورات

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim();
    final rows = ref.watch(teacherStatsProvider).rows;
    final items = rows.where((s) {
      if (_courseId != null && s.courseId != _courseId) return false;
      return q.isEmpty || s.name.contains(q);
    }).toList();
    // عناوين الدورات (من السيرفر إن وُجدت، وإلا من الكتالوج)
    final titles = <String, String>{
      for (final r in rows) r.courseId: r.courseTitle ?? courseById(r.courseId).title,
    };
    final courseIds = titles.keys.toList()
      ..sort((a, b) => titles[a]!.compareTo(titles[b]!));

    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr('tNavStudents')),
        actions: const [LanguageButton(), ThemeButton()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.tr('tSearchStudent'),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip(context.tr('tAllCourses'), _courseId == null,
                    () => setState(() => _courseId = null)),
                for (final id in courseIds)
                  _chip(titles[id]!, _courseId == id,
                      () => setState(() => _courseId = id)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '${context.tr('tTotalStudents')}: ${items.length}',
                style: TextStyle(fontSize: 12.5, color: context.subText),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () =>
                  ref.read(teacherStatsProvider.notifier).refreshFromServer(),
              child: items.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: 320,
                          child: EmptyState(
                            icon: Icons.groups_outlined,
                            text: context.tr('tNoStudents'),
                          ),
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => _StudentTile(row: items[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 150),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        selected: selected,
        onSelected: (_) => onTap(),
      ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  final StudentRow row;
  const _StudentTile({required this.row});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final done = row.progress >= 100;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: primary.withValues(alpha: 0.12),
            child: Text(
              row.name.characters.first,
              style: TextStyle(fontWeight: FontWeight.w800, color: primary),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  row.courseTitle ?? courseById(row.courseId).title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: context.subText),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: row.progress / 100,
                    minHeight: 6,
                    backgroundColor: context.borderColor,
                    color: done ? AppColors.success : AppColors.accent,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context
                            .tr('tProgressPct')
                            .replaceAll('{n}', '${row.progress}'),
                        style: TextStyle(fontSize: 11, color: context.subText),
                      ),
                    ),
                    Text(
                      context
                          .tr('tJoined')
                          .replaceAll('{n}', '${row.daysAgo}'),
                      style: TextStyle(fontSize: 11, color: context.subText),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}