import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';
import 'forms.dart';

/// Courses list (SCR_02): search, filters, course cards.
class CoursesScreen extends ConsumerStatefulWidget {
  const CoursesScreen({super.key});
  @override
  ConsumerState<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends ConsumerState<CoursesScreen> {
  final q = TextEditingController();
  int filter = 0;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final today = satIndex(DateTime.now());
    final query = q.text.trim().toLowerCase();
    final list = d.activeCourses.where((c) {
      if (query.isNotEmpty && !('${c.title} ${c.code} ${c.instructor}'.toLowerCase().contains(query))) return false;
      if (filter == 1) return d.sessionsOf(c.id!).any((s) => s.day == today);
      if (filter == 2) return d.assignmentsOf(c.id!).any((a) => !a.isCompleted);
      return true;
    }).toList();
    return Scaffold(
      floatingActionButton: d.activeSemester == null
          ? null
          : FloatingActionButton(
              heroTag: 'courses',
              tooltip: context.tr('افزودن درس', 'Add course'),
              backgroundColor: p.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: () => showCourseForm(context),
              child: const Icon(Icons.add_rounded),
            ),
      body: Column(children: [
        PageHeader(
          title: context.tr('دروس تحصیلی', 'Courses'),
          subtitle: context.tr('${context.n(d.activeCourses.length)} درس • ${context.n(d.activeCredits)} واحد', '${d.activeCourses.length} courses • ${d.activeCredits} credits'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: TextField(
            controller: q,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: context.tr('جستجوی درس...', 'Search courses...'),
              prefixIcon: Icon(Icons.search_rounded, color: p.mute),
              filled: true,
              fillColor: p.surface,
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: p.outline)),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide(color: p.primary)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: ChipBar(
            labels: [context.tr('همه', 'All'), context.tr('کلاس امروز', 'Today'), context.tr('دارای تمرین فعال', 'With open tasks')],
            selected: filter,
            onSelect: (i) => setState(() => filter = i),
          ),
        ),
        Expanded(
          child: d.activeCourses.isEmpty
              ? Center(child: EmptyState(icon: Icons.menu_book_outlined, title: context.tr('درسی ثبت نشده', 'No courses'), subtitle: context.tr('درس‌های این ترم را اضافه کنید.', 'Add this term’s courses.'),
                  action: context.tr('افزودن درس', 'Add course'), onAction: () => showCourseForm(context)))
              : list.isEmpty
                  ? Center(child: EmptyState(icon: Icons.search_off_rounded, title: context.tr('درسی با این مشخصات نیست', 'No matching courses')))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (_, i) => _CourseCard(course: list[i]),
                    ),
        ),
      ]),
    );
  }
}

class _CourseCard extends ConsumerWidget {
  const _CourseCard({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final color = Color(course.color);
    final sessions = d.sessionsOf(course.id!);
    final days = sessions.map((s) => context.weekday(s.day)).toSet().join(context.tr(' و ', ' & '));
    final openA = d.assignmentsOf(course.id!).where((a) => !a.isCompleted).length;
    final proj = d.projectsOf(course.id!).length;
    final summary = [
      if (openA > 0) context.tr('${context.n(openA)} تمرین', '$openA tasks'),
      if (proj > 0) context.tr('${context.n(proj)} پروژه', '$proj projects'),
      if (d.examsOf(course.id!).any((e) => e.date.isAfter(DateTime.now()))) context.tr('آزمون پیش رو', 'exam ahead'),
    ].join(' • ');
    return AppCard(
      accent: color,
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: course.id!))),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(course.title, style: ts(context, 15, w: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('${course.instructor}${days.isEmpty ? '' : ' • $days'}${sessions.isEmpty ? '' : ' ${context.n(sessions.first.start)}'}', style: ts(context, 11, color: p.mute), maxLines: 2),
          if (summary.isNotEmpty) ...[const SizedBox(height: 4), Text(summary, style: ts(context, 11, w: FontWeight.w700, color: color))],
        ])),
        const SizedBox(width: 10),
        Container(
          width: 64,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(color: color.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            Text(context.n(course.credits), style: ts(context, 16, w: FontWeight.w700, color: color)),
            Text(context.tr('واحد', 'credits'), style: ts(context, 10, color: color)),
          ]),
        ),
      ]),
    );
  }
}
