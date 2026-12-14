import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import '../widgets/month_grid.dart';
import 'course_details_screen.dart';
import 'forms.dart';

/// Academic calendar (SCR_05): Jalali month/week view, coloured markers, day agenda, filters.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime selected = dayOnly(DateTime.now());
  DateTime? month;
  bool week = false;
  int filter = 0; // 0 all, 1 classes, 2 assignments+phases, 3 exams, 4 events
  int? courseFilter;

  bool _keep(AgendaItem i, AppData d) {
    final ok = switch (filter) {
      1 => i.kind == AgendaKind.classSession,
      2 => i.kind == AgendaKind.assignment || i.kind == AgendaKind.phase,
      3 => i.kind == AgendaKind.exam,
      4 => i.kind == AgendaKind.event,
      _ => true,
    };
    if (!ok) return false;
    if (courseFilter == null) return true;
    final r = i.ref;
    return switch (r) {
      Session s => s.courseId == courseFilter,
      Assignment a => a.courseId == courseFilter,
      Exam e => e.courseId == courseFilter,
      ProjectPhase ph => d.projects.any((p) => p.id == ph.projectId && p.courseId == courseFilter),
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final p = context.c;
    month ??= monthStart(context, selected);
    final m = month!;
    // markers for the visible month (dated items only; classes repeat weekly so they are not dotted)
    final dots = <DateTime, List<Color>>{};
    final len = monthLength(context, m);
    for (var i = -7; i < len + 7; i++) {
      final day = DateTime(m.year, m.month, m.day + i);
      final items = d.agendaOn(day, includeClasses: false).where((x) => _keep(x, d)).toList();
      if (items.isNotEmpty) dots[dayOnly(day)] = items.map((x) => Color(x.color)).toSet().toList();
    }
    final agenda = d.agendaOn(selected).where((x) => _keep(x, d)).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'cal',
        tooltip: context.tr('رویداد جدید', 'New event'),
        backgroundColor: p.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        onPressed: () => showEventForm(context, day: selected),
        child: const Icon(Icons.add_rounded),
      ),
      body: Column(children: [
        PageHeader(
          title: context.tr('تقویم دانشگاهی', 'Academic Calendar'),
          subtitle: context.monthTitle(week ? selected : m),
          trailing: Segmented<bool>(items: [(false, context.tr('ماه', 'Month')), (true, context.tr('هفته', 'Week'))], value: week, onChanged: (v) => setState(() => week = v)),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 96), children: [
            AppCard(
              padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
              radius: AppRadius.lg,
              child: Column(children: [
                Row(children: [
                  IconButton(
                    tooltip: context.tr('قبلی', 'Previous'),
                    onPressed: () => setState(() {
                      if (week) {
                        selected = selected.subtract(const Duration(days: 7));
                        month = monthStart(context, selected);
                      } else {
                        month = addMonths(context, m, -1);
                      }
                    }),
                    icon: const Icon(Icons.chevron_right_rounded).flipForLtr(context),
                  ),
                  Expanded(child: Center(child: Text(context.monthTitle(week ? selected : m), style: ts(context, 15, w: FontWeight.w700)))),
                  TextButton(
                    onPressed: () => setState(() {
                      selected = dayOnly(DateTime.now());
                      month = monthStart(context, selected);
                    }),
                    child: Text(context.tr('امروز', 'Today')),
                  ),
                  IconButton(
                    tooltip: context.tr('بعدی', 'Next'),
                    onPressed: () => setState(() {
                      if (week) {
                        selected = selected.add(const Duration(days: 7));
                        month = monthStart(context, selected);
                      } else {
                        month = addMonths(context, m, 1);
                      }
                    }),
                    icon: const Icon(Icons.chevron_left_rounded).flipForLtr(context),
                  ),
                ]),
                GestureDetector(
                  onHorizontalDragEnd: (e) {
                    final v = e.primaryVelocity ?? 0;
                    if (v.abs() < 200) return;
                    final forward = (v > 0) == context.isFa;
                    setState(() => month = addMonths(context, m, forward ? 1 : -1));
                  },
                  child: MonthGrid(month: m, selected: selected, weekOnly: week, dots: dots, onSelect: (d) => setState(() {
                    selected = dayOnly(d);
                    month = monthStart(context, selected);
                  })),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            ChipBar(
              labels: [context.tr('همه', 'All'), context.tr('کلاس‌ها', 'Classes'), context.tr('تکالیف', 'Tasks'), context.tr('آزمون‌ها', 'Exams'), context.tr('رویدادها', 'Events')],
              selected: filter,
              onSelect: (i) => setState(() => filter = i),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<int?>(
              initialValue: courseFilter,
              isDense: true,
              decoration: InputDecoration(labelText: context.tr('فیلتر درس', 'Course filter'), contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10)),
              items: [
                DropdownMenuItem(value: null, child: Text(context.tr('همه دروس', 'All courses'))),
                for (final c in d.activeCourses) DropdownMenuItem(value: c.id, child: Text(c.title)),
              ],
              onChanged: (v) => setState(() => courseFilter = v),
            ),
            const SizedBox(height: 10),
            SectionTitle(context.tr('رویدادهای ${context.longDate(selected).split(' ').take(3).join(' ')}', 'Agenda for ${context.shortDate(selected)}')),
            if (agenda.isEmpty)
              AppCard(padding: const EdgeInsets.all(16), child: Text(context.tr('برای این روز چیزی ثبت نشده.', 'Nothing on this day.'), style: ts(context, 12, color: p.mute))),
            for (final it in agenda)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  accent: Color(it.color),
                  padding: const EdgeInsets.all(14),
                  onTap: () => _open(context, it),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_label(context, it), style: ts(context, 13, w: FontWeight.w700)),
                      if (it.subtitle.isNotEmpty) Text(context.n(it.subtitle), style: ts(context, 11, color: p.mute)),
                    ])),
                    Text(context.time(it.at), style: ts(context, 12, w: FontWeight.w700, color: Color(it.color))),
                  ]),
                ),
              ),
          ]),
        ),
      ]),
    );
  }

  String _label(BuildContext context, AgendaItem i) => switch (i.kind) {
        AgendaKind.classSession => context.tr('کلاس ${i.title}', '${i.title} class'),
        AgendaKind.assignment => context.tr('مهلت ${i.title}', 'Due: ${i.title}'),
        AgendaKind.phase => context.tr('فاز پروژه: ${i.title}', 'Project phase: ${i.title}'),
        _ => i.title,
      };

  void _open(BuildContext context, AgendaItem it) {
    final d = ref.read(appProvider);
    final r = it.ref;
    final (int? course, int tab) = switch (r) {
      Session s => (s.courseId, 0),
      Assignment a => (a.courseId, 1),
      ProjectPhase ph => (d.projects.where((p) => p.id == ph.projectId).firstOrNull?.courseId, 2),
      Exam e => (e.courseId, 3),
      _ => (null, 0),
    };
    if (course != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: course, initialTab: tab)));
    } else if (r is Event) {
      _eventSheet(context, r);
    }
  }

  void _eventSheet(BuildContext context, Event e) {
    showAppSheet(context, Builder(builder: (c) {
      final p = c.c;
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Pill(eventCategoryLabel(c, e.category), fg: p.secondary, bg: p.secondaryContainer),
          const SizedBox(height: 8),
          Text(e.title, style: ts(c, 18, w: FontWeight.w700)),
          const SizedBox(height: 4),
          Text('${c.longDate(e.date)} • ${c.time(e.date)}', style: ts(c, 13, color: p.mute)),
          if (e.location != null && e.location!.isNotEmpty) Text(e.location!, style: ts(c, 13, color: p.mute)),
          if (e.description != null && e.description!.isNotEmpty) ...[const SizedBox(height: 8), Text(e.description!, style: ts(c, 13))],
          if (e.reminderMinutes != null) ...[const SizedBox(height: 8), Row(children: [Icon(Icons.alarm_rounded, size: 18, color: p.primary), const SizedBox(width: 6), Text(reminderLabel(c, e.reminderMinutes!), style: ts(c, 12, color: p.primary))])],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () {
              Navigator.pop(c);
              showEventForm(context, event: e);
            }, child: Text(c.tr('ویرایش', 'Edit')))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton(
              style: OutlinedButton.styleFrom(foregroundColor: p.overdue),
              onPressed: () {
                Navigator.pop(c);
                ref.read(appProvider.notifier).deleteEvent(e.id!);
              },
              child: Text(c.tr('حذف', 'Delete')),
            )),
          ]),
        ]),
      );
    }));
  }
}
