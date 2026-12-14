import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../data/settings.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';
import 'forms.dart';
import 'notifications_screen.dart';
import 'search_screen.dart';
import 'shell.dart';

/// Dashboard (SCR_01 RTL, SCR_11 LTR).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final s = ref.watch(settingsProvider);
    final p = context.c;
    final now = DateTime.now();
    final name = s.studentName.isEmpty ? context.tr('دانشجو', 'Student') : s.studentName;
    final reminders = buildReminders(context, d, s);

    return Scaffold(
      floatingActionButton: d.activeSemester == null
          ? null
          : FloatingActionButton(
              onPressed: () => showQuickAdd(context),
              tooltip: context.tr('ثبت سریع', 'Quick add'),
              backgroundColor: p.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              child: const Icon(Icons.add_rounded),
            ),
      body: Column(children: [
        PageHeader(
          title: context.tr('سلام، $name', 'Welcome, ${name.split(' ').first}'),
          subtitle: context.isFa ? context.longDate(now) : '${context.longDate(now)} • ${d.activeSemester?.title ?? ''}',
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            SquareIconButton(icon: Icons.search_rounded, round: true, tooltip: context.tr('جستجو', 'Search'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchScreen()))),
            const SizedBox(width: 8),
            SquareIconButton(icon: Icons.notifications_none_rounded, round: true, badge: reminders.isNotEmpty, tooltip: context.tr('یادآورها', 'Reminders'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen()))),
          ]),
        ),
        Expanded(
          child: !d.loaded
              ? const Center(child: CircularProgressIndicator())
              : d.activeSemester == null || d.activeCourses.isEmpty
                  ? Center(
                      child: EmptyState(
                        icon: Icons.school_outlined,
                        title: context.tr('هنوز درسی ثبت نشده', 'No courses yet'),
                        subtitle: context.tr('با افزودن اولین درس، برنامه و مهلت‌هایت اینجا نمایش داده می‌شوند.', 'Add your first course and your schedule and deadlines will appear here.'),
                        action: context.tr('افزودن درس', 'Add course'),
                        onAction: () => showCourseForm(context),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: ref.read(appProvider.notifier).reload,
                      child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 96), children: [
                        _kpis(context, d),
                        const SizedBox(height: 14),
                        SectionTitle(context.tr('کلاس‌های امروز', "Today's Timetable"), action: context.tr('مشاهده برنامه', 'Full Schedule'),
                            onAction: () => ref.read(tabProvider.notifier).go(1)),
                        ..._classes(context, d),
                        const SizedBox(height: 14),
                        SectionTitle(context.tr('مهلت‌ها و تکالیف', 'Deadlines'), action: context.tr('همه تکالیف', '${d.openAssignments.length} Active'),
                            onAction: () => ref.read(tabProvider.notifier).go(2)),
                        ..._deadlines(context, d),
                        ..._exams(context, d),
                        ..._events(context, d),
                      ]),
                    ),
        ),
      ]),
    );
  }

  Widget _kpis(BuildContext context, AppData d) {
    final p = context.c;
    final archived = d.archived.where((s) => s.gpa != null).toList();
    final gpa = archived.isEmpty ? null : archived.map((s) => s.gpa!).reduce((a, b) => a + b) / archived.length;
    Widget tile(String label, String value, Color c) => Expanded(
          child: AppCard(
            radius: AppRadius.md,
            padding: const EdgeInsets.all(10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: ts(context, 11, w: FontWeight.w700, color: p.mute), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              FittedBox(child: Text(value, style: ts(context, 17, w: FontWeight.w700, color: c))),
            ]),
          ),
        );
    return Row(children: [
      tile(context.tr('معدل کل', 'Cumulative GPA'), gpa == null ? '—' : context.n(gpa.toStringAsFixed(2)), p.primary),
      const SizedBox(width: 8),
      tile(context.tr('واحدهای جاری', 'Active Credits'), context.tr('${context.n(d.activeCredits)} واحد', '${d.activeCredits} Cr'), p.secondary),
      const SizedBox(width: 8),
      tile(context.tr('تمرین‌های فعال', 'Pending Tasks'), context.tr('${context.n(d.openAssignments.length)} تمرین', '${d.openAssignments.length} Tasks'), p.purple),
    ]);
  }

  List<Widget> _classes(BuildContext context, AppData d) {
    final p = context.c;
    final now = DateTime.now();
    final today = d.sessionsOn(satIndex(now));
    if (today.isEmpty) {
      return [AppCard(padding: const EdgeInsets.all(16), child: Row(children: [
        Icon(Icons.free_breakfast_outlined, color: p.mute),
        const SizedBox(width: 10),
        Text(context.tr('امروز کلاسی ندارید', 'No classes today'), style: ts(context, 13, color: p.mute)),
      ]))];
    }
    final mins = now.hour * 60 + now.minute;
    return [
      for (final s in today)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Builder(builder: (context) {
            final c = d.course(s.courseId)!;
            final live = hm(s.start) <= mins && mins < hm(s.end);
            final done = hm(s.end) <= mins;
            return Opacity(
              opacity: done ? .6 : 1,
              child: AppCard(
                accent: Color(c.color),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: c.id!))),
                child: Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(c.title, style: ts(context, 14, w: FontWeight.w700)),
                    Text(context.tr('کلاس ${context.n(s.room ?? '')} • ${c.instructor}', '${c.instructor} • Room ${s.room ?? ''}'), style: ts(context, 11, color: p.mute)),
                    if (c.topic != null && c.topic!.isNotEmpty)
                      Text(context.tr('مبحث: ${c.topic}', 'Topic: ${c.topic}'), style: ts(context, 10, w: FontWeight.w500, color: p.primary)),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Pill(context.n(s.start), fg: p.primary, bg: p.primaryContainer, size: 11),
                    if (live) ...[const SizedBox(height: 6), Pill(context.tr('در حال برگزاری', 'Active'), fg: p.completed, bg: p.completedBg)],
                  ]),
                ]),
              ),
            );
          }),
        ),
    ];
  }

  List<Widget> _deadlines(BuildContext context, AppData d) {
    final p = context.c;
    final list = d.openAssignments.take(4).toList();
    if (list.isEmpty) {
      return [AppCard(padding: const EdgeInsets.all(16), child: Text(context.tr('تمرین باز ندارید. آفرین!', 'Nothing due. Nice!'), style: ts(context, 13, color: p.mute)))];
    }
    return [
      for (final a in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: a.courseId, initialTab: 1))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(a.title, style: ts(context, 13, w: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis)),
                const SizedBox(width: 8),
                StatusBadge(d.statusOf(a), extendedTo: a.extendedDue),
              ]),
              const SizedBox(height: 4),
              Text(
                context.tr('${d.course(a.courseId)?.title} • پیشرفت: ${context.n(d.itemsOf(a.id!).where((i) => i.done).length)} از ${context.n(d.itemsOf(a.id!).length)} • ${context.relativeDays(a.due)}',
                    'Due: ${context.shortDate(a.due)} • ${context.relativeDays(a.due)}'),
                style: ts(context, 11, color: d.statusOf(a) == TaskStatus.overdue ? p.overdue : (context.isFa ? p.mute : p.extended), w: context.isFa ? FontWeight.w400 : FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ProgressLine(d.progressOf(a)),
            ]),
          ),
        ),
    ];
  }

  List<Widget> _exams(BuildContext context, AppData d) {
    final p = context.c;
    final ex = d.upcomingExams.where((e) => daysBetween(DateTime.now(), e.date) <= 14).take(2);
    return [
      for (final e in ex)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 8),
          child: AppCard(
            color: p.purpleBg,
            border: p.purple,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: e.courseId, initialTab: 3))),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.title, style: ts(context, 13, w: FontWeight.w700, color: p.purpleInk)),
                Text('${context.shortDate(e.date)} • ${context.n(e.room ?? '')} • ${context.relativeDays(e.date)}', style: ts(context, 11, color: p.purpleInk)),
              ])),
              Icon(Icons.star_outline_rounded, color: p.purpleInk, size: 28),
            ]),
          ),
        ),
    ];
  }

  List<Widget> _events(BuildContext context, AppData d) {
    final p = context.c;
    final now = DateTime.now();
    final ev = d.sortedEvents.where((e) => e.date.isAfter(now) && daysBetween(now, e.date) <= 7).take(3).toList();
    if (ev.isEmpty) return const [];
    return [
      const SizedBox(height: 8),
      SectionTitle(context.tr('رویدادهای نزدیک', 'Upcoming events'), action: context.tr('تقویم', 'Calendar'), onAction: () {}),
      for (final e in ev)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            accent: p.secondary,
            onTap: () => showEventForm(context, event: e),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.title, style: ts(context, 13, w: FontWeight.w700)),
                Text('${eventCategoryLabel(context, e.category)} • ${e.location ?? ''}', style: ts(context, 11, color: p.mute)),
              ])),
              Text('${context.shortDate(e.date)}\n${context.time(e.date)}', textAlign: TextAlign.end, style: ts(context, 11, w: FontWeight.w700, color: p.secondary)),
            ]),
          ),
        ),
    ];
  }
}
