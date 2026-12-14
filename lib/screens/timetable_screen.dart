import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';
import 'forms.dart';

/// Weekly timetable (SCR_04): Saturday–Friday tabs, current-time line, conflict detection.
class TimetableScreen extends ConsumerStatefulWidget {
  const TimetableScreen({super.key});
  @override
  ConsumerState<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends ConsumerState<TimetableScreen> {
  int day = satIndex(DateTime.now());
  bool week = false;
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final p = context.c;
    return Scaffold(
      floatingActionButton: d.activeCourses.isEmpty
          ? null
          : FloatingActionButton(
              heroTag: 'tt',
              tooltip: context.tr('افزودن جلسه', 'Add session'),
              backgroundColor: p.primary,
              foregroundColor: Theme.of(context).colorScheme.onPrimary,
              onPressed: () => showSessionForm(context, day: day),
              child: const Icon(Icons.add_rounded),
            ),
      body: Column(children: [
        PageHeader(
          title: context.tr('برنامه هفتگی', 'Weekly Timetable'),
          subtitle: d.activeSemester?.title,
          trailing: Segmented<bool>(items: [(false, context.tr('روز', 'Day')), (true, context.tr('هفته', 'Week'))], value: week, onChanged: (v) => setState(() => week = v)),
        ),
        if (d.activeCourses.isEmpty)
          Expanded(child: Center(child: EmptyState(icon: Icons.calendar_view_week_outlined, title: context.tr('برنامه‌ای ندارید', 'No timetable yet'),
              subtitle: context.tr('ابتدا درس‌هایتان را اضافه کنید.', 'Add your courses first.'), action: context.tr('افزودن درس', 'Add course'), onAction: () => showCourseForm(context))))
        else if (week)
          Expanded(child: _week(context, d))
        else ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: 7,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final on = i == day;
                final has = d.sessionsOn(i).isNotEmpty;
                return GestureDetector(
                  onTap: () => setState(() => day = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? p.primary : p.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: on ? p.primary : p.outline),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(context.isFa ? faWeekdayTabs[i] : enWeekdayTabs[i],
                          style: ts(context, 11, w: on ? FontWeight.w700 : FontWeight.w400, color: on ? Theme.of(context).colorScheme.onPrimary : p.ink)),
                      if (has) Container(width: 4, height: 4, margin: const EdgeInsets.only(top: 2), decoration: BoxDecoration(color: on ? Theme.of(context).colorScheme.onPrimary : p.primary, shape: BoxShape.circle)),
                    ]),
                  ),
                );
              },
            ),
          ),
          Expanded(child: _day(context, d)),
        ],
      ]),
    );
  }

  Widget _day(BuildContext context, AppData d) {
    final p = context.c;
    final list = d.sessionsOn(day);
    final now = DateTime.now();
    final isToday = satIndex(now) == day;
    final mins = now.hour * 60 + now.minute;
    if (list.isEmpty) {
      return Center(child: EmptyState(icon: Icons.event_available_outlined, title: context.tr('${context.weekday(day)} کلاسی ندارید', 'No classes on ${context.weekday(day)}'),
          action: context.tr('افزودن جلسه', 'Add session'), onAction: () => showSessionForm(context, day: day)));
    }
    final ctl = ref.read(appProvider.notifier);
    final children = <Widget>[];
    var lineShown = !isToday;
    for (final s in list) {
      if (!lineShown && hm(s.start) > mins) {
        children.add(_nowLine(context, now));
        lineShown = true;
      }
      final c = d.course(s.courseId)!;
      final conflicts = ctl.conflictsOf(s);
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(
          accent: Color(c.color),
          padding: const EdgeInsets.all(14),
          onTap: () => _actions(context, s, c),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(c.title, style: ts(context, 14, w: FontWeight.w700)),
              Text(context.tr('کلاس ${context.n(s.room ?? '-')} • ${c.instructor}', 'Room ${s.room ?? '-'} • ${c.instructor}'), style: ts(context, 11, color: p.mute)),
              if (conflicts.isNotEmpty) ...[
                const SizedBox(height: 6),
                Pill(context.tr('تداخل با ${d.course(conflicts.first.courseId)?.title}', 'Conflicts with ${d.course(conflicts.first.courseId)?.title}'), fg: p.overdue, bg: p.overdueBg),
              ],
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(context.n(s.start), style: ts(context, 12, w: FontWeight.w700, color: p.secondary)),
              Text(context.n(s.end), style: ts(context, 12, w: FontWeight.w700, color: p.secondary)),
            ]),
          ]),
        ),
      ));
    }
    if (!lineShown) children.add(_nowLine(context, now));
    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 96), children: children);
  }

  Widget _nowLine(BuildContext context, DateTime now) {
    final p = context.c;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 2),
      child: Row(children: [
        Text('${context.tr('زمان جاری', 'Now')} ${context.time(now)}', style: ts(context, 10, w: FontWeight.w700, color: p.overdue)),
        const SizedBox(width: 6),
        Container(width: 8, height: 8, decoration: BoxDecoration(color: p.overdue, shape: BoxShape.circle)),
        Expanded(child: Container(height: 1.5, color: p.overdue)),
      ]),
    );
  }

  Widget _week(BuildContext context, AppData d) {
    final p = context.c;
    final today = satIndex(DateTime.now());
    return ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 96), children: [
      for (var i = 0; i < 7; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            border: i == today ? p.primary : null,
            padding: const EdgeInsets.all(12),
            onTap: () => setState(() {
              day = i;
              week = false;
            }),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 72, child: Text(context.weekday(i), style: ts(context, 12, w: FontWeight.w700, color: i == today ? p.primary : p.ink))),
              Expanded(
                child: d.sessionsOn(i).isEmpty
                    ? Text('—', style: ts(context, 12, color: p.mute))
                    : Wrap(spacing: 6, runSpacing: 6, children: [
                        for (final s in d.sessionsOn(i))
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Color(d.course(s.courseId)!.color).withValues(alpha: .12), borderRadius: BorderRadius.circular(8)),
                            child: Text('${d.course(s.courseId)!.title} ${context.n(s.start)}', style: ts(context, 11, w: FontWeight.w500, color: Color(d.course(s.courseId)!.color))),
                          ),
                      ]),
              ),
            ]),
          ),
        ),
    ]);
  }

  void _actions(BuildContext context, Session s, Course c) {
    showAppSheet(context, Builder(builder: (sc) => Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(c.title, style: ts(sc, 16, w: FontWeight.w700)),
            ListTile(leading: const Icon(Icons.open_in_new_rounded), title: Text(sc.tr('جزئیات درس', 'Course details')), onTap: () {
              Navigator.pop(sc);
              Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: c.id!)));
            }),
            ListTile(leading: const Icon(Icons.edit_outlined), title: Text(sc.tr('ویرایش جلسه', 'Edit session')), onTap: () {
              Navigator.pop(sc);
              showSessionForm(context, session: s);
            }),
            ListTile(leading: Icon(Icons.delete_outline_rounded, color: sc.c.overdue), title: Text(sc.tr('حذف جلسه', 'Delete session'), style: TextStyle(color: sc.c.overdue)), onTap: () {
              Navigator.pop(sc);
              ref.read(appProvider.notifier).deleteSession(s.id!);
            }),
          ]),
        )));
  }
}
