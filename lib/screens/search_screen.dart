import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';
import 'forms.dart';

/// Global search (SCR_10) over courses, assignments, projects, exams, events.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});
  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final q = TextEditingController();
  int filter = 0;
  static const kinds = [null, 'assignment', 'course', 'project', 'exam', 'event'];

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final hits = searchAll(d, q.text).where((h) => kinds[filter] == null || h.kind == kinds[filter]).toList();
    final labels = [context.tr('همه', 'All'), context.tr('تمرین‌ها', 'Assignments'), context.tr('دروس', 'Courses'), context.tr('پروژه‌ها', 'Projects'), context.tr('آزمون‌ها', 'Exams'), context.tr('رویدادها', 'Events')];
    return Scaffold(
      body: Column(children: [
        PageHeader(title: context.tr('جستجوی سراسری', 'Search'), subtitle: context.tr('دروس، تمارین و آزمون‌ها', 'Courses, assignments and exams'), back: true),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: TextField(
            controller: q,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: context.tr('جستجو...', 'Search...'),
              prefixIcon: Icon(Icons.search_rounded, color: p.primary),
              suffixIcon: q.text.isEmpty ? null : IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(q.clear)),
              filled: true,
              fillColor: p.surface,
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: p.primary)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: p.primary, width: 1.5)),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: ChipBar(labels: labels, selected: filter, onSelect: (i) => setState(() => filter = i))),
        const SizedBox(height: 8),
        Expanded(
          child: q.text.trim().isEmpty
              ? Center(child: EmptyState(icon: Icons.manage_search_rounded, title: context.tr('چیزی بنویسید', 'Type to search'), subtitle: context.tr('مثلاً «درخت» یا نام استاد', 'e.g. "trees" or an instructor')))
              : hits.isEmpty
                  ? Center(child: EmptyState(icon: Icons.search_off_rounded, title: context.tr('نتیجه‌ای پیدا نشد', 'No results')))
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: hits.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final h = hits[i];
                        final (label, fg, bg) = switch (h.kind) {
                          'assignment' => (context.tr('تمرین', 'Task'), p.primary, p.primaryContainer),
                          'project' => (context.tr('پروژه', 'Project'), p.purple, p.purpleBg),
                          'course' => (context.tr('درس', 'Course'), p.secondary, p.secondaryContainer),
                          'exam' => (context.tr('آزمون', 'Exam'), p.overdue, p.overdueBg),
                          _ => (context.tr('رویداد', 'Event'), p.extended, p.extendedBg),
                        };
                        return AppCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => _open(h),
                          child: Row(children: [
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(h.title, style: ts(context, 13, w: FontWeight.w700)),
                              Text(context.n(h.subtitle), style: ts(context, 11, color: p.mute)),
                            ])),
                            Pill(label, fg: Theme.of(context).brightness == Brightness.dark ? p.ink : fg, bg: bg),
                          ]),
                        );
                      },
                    ),
        ),
      ]),
    );
  }

  void _open(SearchHit h) {
    final r = h.ref;
    final (int? course, int tab) = switch (r) {
      Course c => (c.id, 0),
      Assignment a => (a.courseId, 1),
      Project pr => (pr.courseId, 2),
      Exam e => (e.courseId, 3),
      _ => (null, 0),
    };
    if (course != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: course, initialTab: tab)));
    } else if (r is Event) {
      showEventForm(context, event: r);
    }
  }
}
