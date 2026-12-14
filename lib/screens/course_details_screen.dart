import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'forms.dart';

/// Course details (SCR_03): overview, assignments (checklists + extension), projects (phases), exams.
class CourseDetailsScreen extends ConsumerStatefulWidget {
  const CourseDetailsScreen({super.key, required this.courseId, this.initialTab = 0});
  final int courseId;
  final int initialTab;
  @override
  ConsumerState<CourseDetailsScreen> createState() => _CourseDetailsScreenState();
}

class _CourseDetailsScreenState extends ConsumerState<CourseDetailsScreen> {
  late int tab = widget.initialTab;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final c = d.course(widget.courseId);
    final p = context.c;
    if (c == null) return const Scaffold(body: SizedBox());
    final tabs = [context.tr('نمای کلی', 'Overview'), context.tr('تمرین‌ها', 'Assignments'), context.tr('پروژه‌ها', 'Projects'), context.tr('آزمون‌ها', 'Exams')];
    final fab = [
      null,
      () => showAssignmentForm(context, courseId: c.id),
      () => showProjectForm(context, c.id!),
      () => showExamForm(context, courseId: c.id),
    ][tab];
    return Scaffold(
      floatingActionButton: fab == null
          ? null
          : FloatingActionButton(onPressed: fab, backgroundColor: p.primary, foregroundColor: Theme.of(context).colorScheme.onPrimary, tooltip: context.tr('افزودن', 'Add'), child: const Icon(Icons.add_rounded)),
      body: Column(children: [
        PageHeader(
          title: c.title,
          subtitle: context.tr('کد درس ${c.code} • ${c.instructor}', '${c.code} • ${c.instructor}'),
          back: true,
          trailing: PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: p.mute),
            onSelected: (v) async {
              if (v == 'edit') showCourseForm(context, course: c);
              if (v == 'delete' && await confirm(context, title: context.tr('حذف درس؟', 'Delete course?'),
                  body: context.tr('همه تمرین‌ها، پروژه‌ها و آزمون‌های این درس هم حذف می‌شوند.', 'All its assignments, projects and exams are deleted too.'), ok: context.tr('حذف', 'Delete'), danger: true)) {
                await ref.read(appProvider.notifier).deleteCourse(c.id!);
                if (context.mounted) Navigator.pop(context);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'edit', child: Text(context.tr('ویرایش درس', 'Edit course'))),
              PopupMenuItem(value: 'delete', child: Text(context.tr('حذف درس', 'Delete course'), style: TextStyle(color: p.overdue))),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.outline)),
            child: Row(children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => tab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(color: i == tab ? p.primaryContainer : Colors.transparent, borderRadius: BorderRadius.circular(10)),
                      child: Center(child: FittedBox(child: Text(tabs[i], style: ts(context, 12, w: i == tab ? FontWeight.w700 : FontWeight.w400, color: i == tab ? p.primary : p.mute)))),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: switch (tab) {
                0 => _Overview(course: c),
                1 => _Assignments(course: c),
                2 => _Projects(course: c),
                _ => _Exams(course: c),
              },
            ),
          ),
        ),
      ]),
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final as = d.assignmentsOf(course.id!);
    final done = as.where((a) => a.isCompleted).length;
    Widget row(IconData i, String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Icon(i, size: 18, color: p.mute),
            const SizedBox(width: 10),
            Text(k, style: ts(context, 12, color: p.mute)),
            const SizedBox(width: 12),
            Expanded(child: Text(v, style: ts(context, 13, w: FontWeight.w700), textAlign: TextAlign.end)),
          ]),
        );
    return ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 96), children: [
      AppCard(
        accent: Color(course.color),
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          row(Icons.person_outline_rounded, context.tr('استاد', 'Instructor'), course.instructor),
          row(Icons.tag_rounded, context.tr('کد درس', 'Code'), course.code),
          row(Icons.layers_outlined, context.tr('تعداد واحد', 'Credits'), context.n(course.credits)),
          row(Icons.meeting_room_outlined, context.tr('کلاس', 'Room'), context.n(course.room ?? '-')),
          if (course.topic != null && course.topic!.isNotEmpty) row(Icons.lightbulb_outline_rounded, context.tr('مبحث جاری', 'Current topic'), course.topic!),
        ]),
      ),
      const SizedBox(height: 12),
      AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text(context.tr('پیشرفت تمرین‌ها', 'Assignments done'), style: ts(context, 13, w: FontWeight.w700)),
            const Spacer(),
            Text(context.tr('${context.n(done)} از ${context.n(as.length)}', '$done of ${as.length}'), style: ts(context, 12, w: FontWeight.w700, color: p.primary)),
          ]),
          const SizedBox(height: 10),
          ProgressLine(as.isEmpty ? 0 : done / as.length, color: Color(course.color), height: 7),
        ]),
      ),
      const SizedBox(height: 6),
      SectionTitle(context.tr('جلسات هفتگی', 'Weekly sessions'), action: context.tr('افزودن جلسه', 'Add session'), onAction: () => showSessionForm(context, courseId: course.id)),
      if (d.sessionsOf(course.id!).isEmpty)
        Text(context.tr('هنوز جلسه‌ای ثبت نشده.', 'No sessions yet.'), style: ts(context, 12, color: p.mute)),
      for (final s in d.sessionsOf(course.id!))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            onTap: () => showSessionForm(context, session: s),
            child: Row(children: [
              Icon(Icons.schedule_rounded, color: p.secondary, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(context.weekday(s.day), style: ts(context, 13, w: FontWeight.w700))),
              Text('${context.n(s.start)} – ${context.n(s.end)}', style: ts(context, 12, w: FontWeight.w700, color: p.secondary)),
            ]),
          ),
        ),
    ]);
  }
}

class _Assignments extends ConsumerWidget {
  const _Assignments({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final list = d.assignmentsOf(course.id!);
    if (list.isEmpty) {
      return Center(child: EmptyState(icon: Icons.assignment_outlined, title: context.tr('تمرینی ثبت نشده', 'No assignments'),
          action: context.tr('تمرین جدید', 'New assignment'), onAction: () => showAssignmentForm(context, courseId: course.id)));
    }
    final open = list.where((a) => !a.isCompleted).toList();
    final closed = list.where((a) => a.isCompleted).toList();
    return ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 96), children: [
      for (final a in open) Padding(padding: const EdgeInsets.only(bottom: 12), child: AssignmentCard(a: a)),
      if (closed.isNotEmpty) SectionTitle(context.tr('تحویل‌شده', 'Completed')),
      for (final a in closed) Padding(padding: const EdgeInsets.only(bottom: 12), child: AssignmentCard(a: a)),
    ]);
  }
}

class AssignmentCard extends ConsumerWidget {
  const AssignmentCard({super.key, required this.a});
  final Assignment a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final ctl = ref.read(appProvider.notifier);
    final p = context.c;
    final items = d.itemsOf(a.id!);
    final status = d.statusOf(a);
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(a.title, style: ts(context, 14, w: FontWeight.w700, color: a.isCompleted ? p.mute : p.ink).copyWith(decoration: a.isCompleted ? TextDecoration.lineThrough : null))),
          const SizedBox(width: 8),
          StatusBadge(status, extendedTo: a.extendedDue),
        ]),
        const SizedBox(height: 6),
        Text(context.tr('مهلت رسمی: ${context.dateTime(a.originalDue)}', 'Original due: ${context.dateTime(a.originalDue)}'),
            style: ts(context, 11, color: p.mute).copyWith(decoration: a.extendedDue != null ? TextDecoration.lineThrough : null)),
        if (a.extendedDue != null)
          Text(context.tr('مهلت جدید: ${context.dateTime(a.extendedDue!)}', 'Extended to: ${context.dateTime(a.extendedDue!)}'), style: ts(context, 11, w: FontWeight.w700, color: p.extended)),
        if (a.extensionNote != null) Text(a.extensionNote!, style: ts(context, 11, color: p.mute)),
        if (!a.isCompleted) Text(context.relativeDays(a.due), style: ts(context, 11, w: FontWeight.w700, color: status == TaskStatus.overdue ? p.overdue : p.primary)),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(context.tr('چک‌لیست سوالات (${context.n(items.where((i) => i.done).length)} از ${context.n(items.length)}):', 'Checklist (${items.where((i) => i.done).length} of ${items.length}):'),
              style: ts(context, 12, w: FontWeight.w700)),
          const SizedBox(height: 4),
          for (final i in items)
            InkWell(
              onTap: () => ctl.toggleChecklist(i),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Icon(i.done ? Icons.check_circle_outline_rounded : Icons.radio_button_unchecked_rounded, key: ValueKey(i.done), color: i.done ? p.completed : p.mute, size: 24),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(i.title, style: ts(context, 12, color: i.done ? p.mute : p.ink))),
                ]),
              ),
            ),
          const SizedBox(height: 6),
          ProgressLine(d.progressOf(a)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          if (!a.isCompleted) ...[
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42), backgroundColor: p.extendedBg, foregroundColor: p.extended, side: BorderSide(color: p.extendedBorder)),
                onPressed: () => showExtendSheet(context, a),
                icon: const Icon(Icons.update_rounded, size: 18),
                label: FittedBox(child: Text(context.tr('تمدید مهلت', 'Extend'))),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(42), foregroundColor: a.isCompleted ? p.mute : p.completed),
              onPressed: () => ctl.toggleAssignment(a),
              icon: Icon(a.isCompleted ? Icons.undo_rounded : Icons.done_all_rounded, size: 18),
              label: FittedBox(child: Text(a.isCompleted ? context.tr('بازگشایی', 'Reopen') : context.tr('تحویل شد', 'Mark done'))),
            ),
          ),
          IconButton(
            tooltip: context.tr('افزودن سوال', 'Add item'),
            onPressed: () => _addItem(context, ref),
            icon: Icon(Icons.playlist_add_rounded, color: p.primary),
          ),
          IconButton(
            tooltip: context.tr('حذف', 'Delete'),
            onPressed: () async {
              if (await confirm(context, title: context.tr('حذف تمرین؟', 'Delete assignment?'), body: a.title, ok: context.tr('حذف', 'Delete'), danger: true)) {
                ctl.deleteAssignment(a.id!);
              }
            },
            icon: Icon(Icons.delete_outline_rounded, color: p.mute),
          ),
        ]),
      ]),
    );
  }

  void _addItem(BuildContext context, WidgetRef ref) {
    final t = TextEditingController();
    showAppSheet(context, SheetForm(
      title: context.tr('افزودن مورد به چک‌لیست', 'Add checklist item'),
      action: context.tr('افزودن', 'Add'),
      onSubmit: () {
        if (t.text.trim().isNotEmpty) ref.read(appProvider.notifier).addChecklist(a.id!, t.text.trim());
        Navigator.pop(context);
      },
      children: [TextField(controller: t, autofocus: true, decoration: InputDecoration(labelText: context.tr('عنوان', 'Title')))],
    ));
  }
}

class _Projects extends ConsumerWidget {
  const _Projects({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final ctl = ref.read(appProvider.notifier);
    final p = context.c;
    final list = d.projectsOf(course.id!);
    if (list.isEmpty) {
      return Center(child: EmptyState(icon: Icons.account_tree_outlined, title: context.tr('پروژه‌ای ثبت نشده', 'No projects'),
          action: context.tr('پروژه جدید', 'New project'), onAction: () => showProjectForm(context, course.id!)));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 96), children: [
      for (final pr in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(pr.title, style: ts(context, 14, w: FontWeight.w700))),
                Text('${context.n((d.projectProgress(pr) * 100).round())}٪'.replaceAll('٪', context.isFa ? '٪' : '%'), style: ts(context, 13, w: FontWeight.w700, color: p.purple)),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    if (await confirm(context, title: context.tr('حذف پروژه؟', 'Delete project?'), body: pr.title, ok: context.tr('حذف', 'Delete'), danger: true)) ctl.deleteProject(pr.id!);
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: p.mute, size: 20),
                ),
              ]),
              if (pr.description != null && pr.description!.isNotEmpty) Text(pr.description!, style: ts(context, 11, color: p.mute)),
              Text(context.tr('مهلت نهایی: ${context.shortDate(pr.deadline)} • ${context.relativeDays(pr.deadline)}', 'Final: ${context.shortDate(pr.deadline)} • ${context.relativeDays(pr.deadline)}'), style: ts(context, 11, color: p.mute)),
              const SizedBox(height: 10),
              ProgressLine(d.projectProgress(pr), color: p.purple, height: 6),
              const SizedBox(height: 8),
              for (final ph in d.phasesOf(pr.id!))
                Theme(
                  data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsetsDirectional.only(start: 34, bottom: 6),
                    initiallyExpanded: !d.phaseDone(ph) && ph.deadline.isAfter(DateTime.now().subtract(const Duration(days: 1))),
                    leading: Icon(d.phaseDone(ph) ? Icons.check_circle_rounded : Icons.timelapse_rounded, color: d.phaseDone(ph) ? p.completed : (ph.deadline.isBefore(DateTime.now()) ? p.overdue : p.purple)),
                    title: Text(ph.title, style: ts(context, 13, w: FontWeight.w700)),
                    subtitle: Text('${context.shortDate(ph.deadline)} • ${context.n(d.tasksOf(ph.id!).where((t) => t.done).length)}/${context.n(d.tasksOf(ph.id!).length)}', style: ts(context, 11, color: p.mute)),
                    children: [
                      for (final t in d.tasksOf(ph.id!))
                        CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: t.done,
                          onChanged: (_) => ctl.toggleTask(t),
                          title: Text(t.title, style: ts(context, 12, color: t.done ? p.mute : p.ink).copyWith(decoration: t.done ? TextDecoration.lineThrough : null)),
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: () {
                            final tc = TextEditingController();
                            showAppSheet(context, SheetForm(
                              title: context.tr('وظیفه جدید در ${ph.title}', 'New task in ${ph.title}'),
                              action: context.tr('افزودن', 'Add'),
                              onSubmit: () {
                                if (tc.text.trim().isNotEmpty) ctl.addTask(ph.id!, tc.text.trim());
                                Navigator.pop(context);
                              },
                              children: [TextField(controller: tc, autofocus: true, decoration: InputDecoration(labelText: context.tr('عنوان', 'Title')))],
                            ));
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: Text(context.tr('افزودن وظیفه', 'Add task')),
                        ),
                      ),
                    ],
                  ),
                ),
            ]),
          ),
        ),
    ]);
  }
}

class _Exams extends ConsumerWidget {
  const _Exams({required this.course});
  final Course course;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final ctl = ref.read(appProvider.notifier);
    final p = context.c;
    final list = d.examsOf(course.id!);
    if (list.isEmpty) {
      return Center(child: EmptyState(icon: Icons.star_outline_rounded, title: context.tr('آزمونی ثبت نشده', 'No exams'),
          action: context.tr('آزمون جدید', 'New exam'), onAction: () => showExamForm(context, courseId: course.id)));
    }
    return ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 96), children: [
      for (final e in list)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Pill(switch (e.type) { ExamType.quiz => context.tr('کوییز', 'Quiz'), ExamType.midterm => context.tr('میان‌ترم', 'Midterm'), ExamType.finalExam => context.tr('پایان‌ترم', 'Final') },
                    fg: Theme.of(context).brightness == Brightness.dark ? p.purpleInk : p.purple, bg: p.purpleBg),
                const SizedBox(width: 8),
                Expanded(child: Text(e.title, style: ts(context, 14, w: FontWeight.w700))),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    if (await confirm(context, title: context.tr('حذف آزمون؟', 'Delete exam?'), body: e.title, ok: context.tr('حذف', 'Delete'), danger: true)) ctl.deleteExam(e.id!);
                  },
                  icon: Icon(Icons.delete_outline_rounded, color: p.mute, size: 20),
                ),
              ]),
              const SizedBox(height: 6),
              Text('${context.longDate(e.date)} • ${context.time(e.date)}', style: ts(context, 12, w: FontWeight.w500)),
              Text('${context.n(e.room ?? '')}${e.date.isAfter(DateTime.now()) ? ' • ${context.relativeDays(e.date)}' : ' • ${context.tr('برگزار شد', 'Done')}'}', style: ts(context, 11, color: p.mute)),
              if (e.topics != null && e.topics!.isNotEmpty) Text(context.tr('مباحث: ${e.topics}', 'Topics: ${e.topics}'), style: ts(context, 11, color: p.mute)),
              const SizedBox(height: 10),
              Text(context.tr('وضعیت آمادگی', 'Readiness'), style: ts(context, 12, w: FontWeight.w700)),
              const SizedBox(height: 6),
              Segmented<int>(
                items: [(0, context.tr('آماده نیستم', 'Not ready')), (1, context.tr('در حال مرور', 'Reviewing')), (2, context.tr('آماده‌ام', 'Ready'))],
                value: e.readiness,
                onChanged: (v) => ctl.saveExam(e.copyWith(readiness: v)),
              ),
            ]),
          ),
        ),
    ]);
  }
}
