import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/settings.dart';
import '../widgets/common.dart';
import 'course_details_screen.dart';

class Reminder {
  final IconData icon;
  final Color color;
  final String title, subtitle, when;
  final DateTime at;
  final int? courseId, tab;
  const Reminder(this.icon, this.color, this.title, this.subtitle, this.when, this.at, {this.courseId, this.tab});
}

/// Local reminders derived from the data (rule 6: they follow deadline changes and
/// disappear when the activity is completed), plus the local history log (backups).
List<Reminder> buildReminders(BuildContext context, AppData d, Settings s) {
  if (!s.notifications) return const [];
  final p = context.c;
  final now = DateTime.now();
  final out = <Reminder>[];
  final mins = now.hour * 60 + now.minute;
  for (final ses in d.sessionsOn(satIndex(now))) {
    final left = hm(ses.start) - mins;
    if (left > 0 && left <= 180) {
      final c = d.course(ses.courseId)!;
      out.add(Reminder(Icons.calendar_today_outlined, p.primary, context.tr('کلاس در ${context.n(left)} دقیقه آینده', 'Class in $left minutes'),
          '${c.title} • ${context.tr('کلاس', 'Room')} ${context.n(ses.room ?? '')}', context.tr('${context.n(left)} دقیقه قبل', '$left min'), now, courseId: c.id, tab: 0));
    }
  }
  for (final a in d.openAssignments) {
    final days = daysBetween(now, a.due);
    if (days < 0) {
      out.add(Reminder(Icons.error_outline_rounded, p.overdue, context.tr('مهلت گذشته: ${a.title}', 'Overdue: ${a.title}'), d.course(a.courseId)?.title ?? '',
          context.relativeDays(a.due), a.due, courseId: a.courseId, tab: 1));
    } else if (days <= 3) {
      out.add(Reminder(Icons.assignment_late_outlined, p.extended, context.tr('مهلت تحویل ${context.relativeDays(a.due) == 'فردا' ? 'فردا' : context.shortDate(a.due)} ${context.time(a.due)}', 'Due ${context.shortDate(a.due)} ${context.time(a.due)}'),
          a.title, context.relativeDays(a.due), a.due, courseId: a.courseId, tab: 1));
    }
  }
  for (final e in d.upcomingExams.where((e) => daysBetween(now, e.date) <= 7)) {
    out.add(Reminder(Icons.star_outline_rounded, p.purple, context.tr('یادآور آزمون: ${e.title}', 'Exam: ${e.title}'), '${d.course(e.courseId)?.title} • ${context.n(e.room ?? '')}',
        context.relativeDays(e.date), e.date, courseId: e.courseId, tab: 3));
  }
  for (final e in d.events.where((e) => e.reminderMinutes != null && e.date.isAfter(now) && daysBetween(now, e.date) <= 3)) {
    out.add(Reminder(Icons.event_outlined, p.secondary, e.title, e.location ?? '', context.relativeDays(e.date), e.date));
  }
  out.sort((a, b) => a.at.compareTo(b.at));
  return out;
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final s = ref.watch(settingsProvider);
    final p = context.c;
    final list = buildReminders(context, d, s);
    final log = s.log.map((l) {
      final i = l.indexOf('|');
      return (DateTime.fromMillisecondsSinceEpoch(int.parse(l.substring(0, i))), l.substring(i + 1));
    }).toList();
    return Scaffold(
      body: Column(children: [
        PageHeader(title: context.tr('یادآورها و اعلان‌ها', 'Reminders'), subtitle: context.tr('اعلان‌های محلی', 'Local notifications'), back: true),
        Expanded(
          child: list.isEmpty && log.isEmpty
              ? Center(child: EmptyState(icon: Icons.notifications_off_outlined, title: context.tr('اعلانی ندارید', 'All caught up'),
                  subtitle: s.notifications ? context.tr('یادآورهای کلاس، مهلت‌ها و آزمون‌ها اینجا نمایش داده می‌شوند.', 'Class, deadline and exam reminders show up here.') : context.tr('اعلان‌ها در پروفایل خاموش است.', 'Notifications are off in Profile.')))
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final r in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        onTap: r.courseId == null ? null : () => Navigator.push(context, MaterialPageRoute(builder: (_) => CourseDetailsScreen(courseId: r.courseId!, initialTab: r.tab ?? 0))),
                        child: Row(children: [
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: r.color.withValues(alpha: .12), shape: BoxShape.circle), child: Icon(r.icon, color: r.color)),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(r.title, style: ts(context, 13, w: FontWeight.w700)),
                            Text(r.subtitle, style: ts(context, 11, color: p.mute)),
                          ])),
                          Text(r.when, style: ts(context, 11, w: FontWeight.w700, color: r.color)),
                        ]),
                      ),
                    ),
                  for (final l in log.take(5))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          Container(width: 44, height: 44, decoration: BoxDecoration(color: p.completedBg, shape: BoxShape.circle), child: Icon(Icons.storage_rounded, color: p.completed)),
                          const SizedBox(width: 12),
                          Expanded(child: Text(l.$2, style: ts(context, 13, w: FontWeight.w700))),
                          Text(context.relativeDays(l.$1), style: ts(context, 11, w: FontWeight.w700, color: p.completed)),
                        ]),
                      ),
                    ),
                ]),
        ),
      ]),
    );
  }
}
