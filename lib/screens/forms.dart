import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import '../widgets/month_grid.dart';

/// Shared scaffold for bottom-sheet forms: title, close button, fields, primary action.
class SheetForm extends StatelessWidget {
  const SheetForm({super.key, required this.title, required this.children, required this.action, required this.onSubmit, this.subtitle, this.actionColor});
  final String title, action;
  final String? subtitle;
  final List<Widget> children;
  final VoidCallback onSubmit;
  final Color? actionColor;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: Text(title, style: ts(context, 18, w: FontWeight.w700))),
          IconButton(onPressed: () => Navigator.pop(context), icon: Icon(Icons.close_rounded, color: p.mute), tooltip: context.tr('بستن', 'Close')),
        ]),
        if (subtitle != null) Text(subtitle!, style: ts(context, 13, w: FontWeight.w700, color: p.primary)),
        const SizedBox(height: 14),
        for (final c in children) Padding(padding: const EdgeInsets.only(bottom: 12), child: c),
        const SizedBox(height: 4),
        FilledButton(onPressed: onSubmit, style: actionColor == null ? null : FilledButton.styleFrom(backgroundColor: actionColor), child: Text(action)),
      ]),
    );
  }
}

String? _required(BuildContext c, String v) => v.trim().isEmpty ? c.tr('این فیلد الزامی است', 'Required') : null;

// ---------------------------------------------------------------- course
Future<void> showCourseForm(BuildContext context, {Course? course}) => showAppSheet(context, _CourseForm(course: course));

class _CourseForm extends ConsumerStatefulWidget {
  const _CourseForm({this.course});
  final Course? course;
  @override
  ConsumerState<_CourseForm> createState() => _CourseFormState();
}

class _CourseFormState extends ConsumerState<_CourseForm> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(text: widget.course?.title);
  late final code = TextEditingController(text: widget.course?.code);
  late final teacher = TextEditingController(text: widget.course?.instructor);
  late final room = TextEditingController(text: widget.course?.room);
  late int credits = widget.course?.credits ?? 3;
  late int color = widget.course?.color ?? courseColors.first;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return Form(
      key: form,
      child: SheetForm(
        title: widget.course == null ? context.tr('افزودن درس', 'Add course') : context.tr('ویرایش درس', 'Edit course'),
        action: context.tr('ذخیره درس', 'Save course'),
        onSubmit: () async {
          if (!form.currentState!.validate()) return;
          final sem = ref.read(appProvider).activeSemester;
          if (sem == null) {
            toast(context, context.tr('ابتدا یک نیم‌سال بسازید', 'Create a semester first'));
            return;
          }
          await ref.read(appProvider.notifier).saveCourse(Course(id: widget.course?.id, semesterId: widget.course?.semesterId ?? sem.id!, title: title.text.trim(),
              code: code.text.trim(), instructor: teacher.text.trim(), credits: credits, color: color, room: room.text.trim(), topic: widget.course?.topic));
          if (context.mounted) Navigator.pop(context);
        },
        children: [
          TextFormField(controller: title, decoration: InputDecoration(labelText: context.tr('نام درس', 'Course title')), validator: (v) => _required(context, v ?? '')),
          Row(children: [
            Expanded(child: TextFormField(controller: code, decoration: InputDecoration(labelText: context.tr('کد درس', 'Code')), validator: (v) => _required(context, v ?? ''))),
            const SizedBox(width: 10),
            Expanded(child: TextFormField(controller: room, decoration: InputDecoration(labelText: context.tr('کلاس', 'Room')))),
          ]),
          TextFormField(controller: teacher, decoration: InputDecoration(labelText: context.tr('استاد', 'Instructor')), validator: (v) => _required(context, v ?? '')),
          Row(children: [
            Text(context.tr('تعداد واحد', 'Credits'), style: ts(context, 13, w: FontWeight.w700)),
            const Spacer(),
            IconButton.outlined(onPressed: credits > 1 ? () => setState(() => credits--) : null, icon: const Icon(Icons.remove_rounded)),
            SizedBox(width: 40, child: Center(child: Text(context.n(credits), style: ts(context, 18, w: FontWeight.w700)))),
            IconButton.outlined(onPressed: credits < 6 ? () => setState(() => credits++) : null, icon: const Icon(Icons.add_rounded)),
          ]),
          Text(context.tr('رنگ درس', 'Colour'), style: ts(context, 13, w: FontWeight.w700)),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (final c in courseColors)
              GestureDetector(
                onTap: () => setState(() => color = c),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: 34, height: 34,
                  decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle, border: Border.all(color: c == color ? p.ink : Colors.transparent, width: 2.5)),
                  child: c == color ? const Icon(Icons.check_rounded, color: Colors.white, size: 18) : null,
                ),
              ),
          ]),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- timetable session
Future<void> showSessionForm(BuildContext context, {Session? session, int? day, int? courseId}) =>
    showAppSheet(context, _SessionForm(session: session, day: day, courseId: courseId));

class _SessionForm extends ConsumerStatefulWidget {
  const _SessionForm({this.session, this.day, this.courseId});
  final Session? session;
  final int? day, courseId;
  @override
  ConsumerState<_SessionForm> createState() => _SessionFormState();
}

class _SessionFormState extends ConsumerState<_SessionForm> {
  late int? courseId = widget.session?.courseId ?? widget.courseId;
  late int day = widget.session?.day ?? widget.day ?? 0;
  late String start = widget.session?.start ?? '08:00';
  late String end = widget.session?.end ?? '10:00';
  late final room = TextEditingController(text: widget.session?.room);

  Future<void> _time(bool isStart) async {
    final cur = hm(isStart ? start : end);
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!),
    );
    if (t != null) setState(() => isStart ? start = hmStr(t.hour * 60 + t.minute) : end = hmStr(t.hour * 60 + t.minute));
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final draft = Session(id: widget.session?.id, courseId: courseId ?? -1, day: day, start: start, end: end, room: room.text);
    final conflicts = courseId == null ? <Session>[] : ref.read(appProvider.notifier).conflictsOf(draft);
    final validTime = hm(start) < hm(end);
    return SheetForm(
      title: widget.session == null ? context.tr('افزودن جلسه کلاس', 'Add class session') : context.tr('ویرایش جلسه', 'Edit session'),
      action: context.tr('ذخیره جلسه', 'Save session'),
      onSubmit: () async {
        if (courseId == null || !validTime) {
          toast(context, context.tr('درس و زمان معتبر انتخاب کنید', 'Pick a course and a valid time'));
          return;
        }
        await ref.read(appProvider.notifier).saveSession(draft);
        if (context.mounted) Navigator.pop(context);
      },
      children: [
        DropdownButtonFormField<int>(
          initialValue: courseId,
          decoration: InputDecoration(labelText: context.tr('درس', 'Course')),
          items: [for (final c in d.activeCourses) DropdownMenuItem(value: c.id, child: Text(c.title))],
          onChanged: (v) => setState(() {
            courseId = v;
            room.text = d.course(v!)?.room ?? room.text;
          }),
        ),
        DropdownButtonFormField<int>(
          initialValue: day,
          decoration: InputDecoration(labelText: context.tr('روز', 'Day')),
          items: [for (var i = 0; i < 7; i++) DropdownMenuItem(value: i, child: Text(context.weekday(i)))],
          onChanged: (v) => setState(() => day = v!),
        ),
        Row(children: [
          Expanded(child: _timeBox(context, context.tr('شروع', 'Start'), start, () => _time(true))),
          const SizedBox(width: 10),
          Expanded(child: _timeBox(context, context.tr('پایان', 'End'), end, () => _time(false))),
        ]),
        TextField(controller: room, decoration: InputDecoration(labelText: context.tr('مکان برگزاری', 'Room'))),
        if (!validTime) Text(context.tr('ساعت پایان باید بعد از شروع باشد', 'End must be after start'), style: ts(context, 12, color: p.overdue)),
        if (conflicts.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: p.extendedBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.extendedBorder)),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded, color: p.extended),
              const SizedBox(width: 8),
              Expanded(child: Text(context.tr('تداخل با ${d.course(conflicts.first.courseId)?.title} (${context.n(conflicts.first.start)})',
                  'Overlaps ${d.course(conflicts.first.courseId)?.title} (${conflicts.first.start})'), style: ts(context, 12, w: FontWeight.w500, color: p.extended))),
            ]),
          ),
      ],
    );
  }

  Widget _timeBox(BuildContext context, String label, String v, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InputDecorator(decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.schedule_rounded, size: 20)), child: Text(context.n(v), style: ts(context, 14))),
      );
}

// ---------------------------------------------------------------- assignment
Future<void> showAssignmentForm(BuildContext context, {int? courseId}) => showAppSheet(context, _AssignmentForm(courseId: courseId));

class _AssignmentForm extends ConsumerStatefulWidget {
  const _AssignmentForm({this.courseId});
  final int? courseId;
  @override
  ConsumerState<_AssignmentForm> createState() => _AssignmentFormState();
}

class _AssignmentFormState extends ConsumerState<_AssignmentForm> {
  final form = GlobalKey<FormState>();
  final title = TextEditingController();
  final desc = TextEditingController();
  final items = TextEditingController();
  late int? courseId = widget.courseId;
  DateTime due = dayOnly(DateTime.now()).add(const Duration(days: 7, hours: 23, minutes: 59));

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    return Form(
      key: form,
      child: SheetForm(
        title: context.tr('تمرین جدید', 'New assignment'),
        action: context.tr('ثبت تمرین', 'Add assignment'),
        onSubmit: () async {
          if (!form.currentState!.validate() || courseId == null) return;
          await ref.read(appProvider.notifier).saveAssignment(
              Assignment(courseId: courseId!, title: title.text.trim(), description: desc.text.trim(), assignedAt: DateTime.now(), originalDue: due),
              checklist: items.text.split('\n'));
          if (context.mounted) Navigator.pop(context);
        },
        children: [
          if (widget.courseId == null)
            DropdownButtonFormField<int>(
              initialValue: courseId,
              decoration: InputDecoration(labelText: context.tr('درس', 'Course')),
              validator: (v) => v == null ? context.tr('درس را انتخاب کنید', 'Pick a course') : null,
              items: [for (final c in d.activeCourses) DropdownMenuItem(value: c.id, child: Text(c.title))],
              onChanged: (v) => setState(() => courseId = v),
            ),
          TextFormField(controller: title, decoration: InputDecoration(labelText: context.tr('عنوان', 'Title')), validator: (v) => _required(context, v ?? '')),
          TextField(controller: desc, maxLines: 2, decoration: InputDecoration(labelText: context.tr('توضیحات', 'Description'))),
          DateField(label: context.tr('مهلت تحویل', 'Due'), value: due, onChanged: (v) => setState(() => due = v)),
          TextField(controller: items, maxLines: 4, minLines: 2,
              decoration: InputDecoration(labelText: context.tr('چک‌لیست سوالات (هر خط یک مورد)', 'Checklist (one item per line)'))),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- extend deadline (SCR_Sup_04)
Future<void> showExtendSheet(BuildContext context, Assignment a) => showAppSheet(context, _ExtendSheet(a: a));

class _ExtendSheet extends ConsumerStatefulWidget {
  const _ExtendSheet({required this.a});
  final Assignment a;
  @override
  ConsumerState<_ExtendSheet> createState() => _ExtendSheetState();
}

class _ExtendSheetState extends ConsumerState<_ExtendSheet> {
  late DateTime due = (widget.a.extendedDue ?? widget.a.originalDue).add(const Duration(days: 3));
  late final note = TextEditingController(text: widget.a.extensionNote);

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    return SheetForm(
      title: context.tr('تمدید مهلت', 'Extend deadline'),
      subtitle: widget.a.title,
      action: context.tr('ثبت تمدید', 'Save extension'),
      actionColor: p.extended,
      onSubmit: () async {
        if (!due.isAfter(widget.a.originalDue)) {
          toast(context, context.tr('مهلت جدید باید بعد از مهلت اولیه باشد', 'New deadline must be after the original'));
          return;
        }
        await ref.read(appProvider.notifier).extendDeadline(widget.a, due, note.text.trim().isEmpty ? null : note.text.trim());
        if (context.mounted) {
          Navigator.pop(context);
          toast(context, context.tr('مهلت تمدید شد', 'Deadline extended'));
        }
      },
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: p.extendedBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.extendedBorder)),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(context.tr('مهلت اولیه', 'Original'), style: ts(context, 11, color: p.mute)),
              Text(context.shortDate(widget.a.originalDue), style: ts(context, 13, w: FontWeight.w500, color: p.mute).copyWith(decoration: TextDecoration.lineThrough)),
            ])),
            Icon(Icons.arrow_forward_rounded, color: p.extended),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: () async {
                  final d = await pickDateTime(context, due);
                  if (d != null) setState(() => due = d);
                },
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('مهلت جدید (لمس کنید)', 'New (tap to change)'), style: ts(context, 11, color: p.extended)),
                  Text(context.dateTime(due), style: ts(context, 13, w: FontWeight.w700, color: p.extended)),
                ]),
              ),
            ),
          ]),
        ),
        Text(context.tr('توضیحات:', 'Notes:'), style: ts(context, 13, w: FontWeight.w700)),
        TextField(controller: note, maxLines: 3, decoration: InputDecoration(hintText: context.tr('مثلاً هماهنگی با استاد', 'e.g. agreed with instructor'))),
      ],
    );
  }
}

// ---------------------------------------------------------------- project (multi-phase)
Future<void> showProjectForm(BuildContext context, int courseId) => showAppSheet(context, _ProjectForm(courseId: courseId));

class _ProjectForm extends ConsumerStatefulWidget {
  const _ProjectForm({required this.courseId});
  final int courseId;
  @override
  ConsumerState<_ProjectForm> createState() => _ProjectFormState();
}

class _ProjectFormState extends ConsumerState<_ProjectForm> {
  final title = TextEditingController();
  final desc = TextEditingController();
  final phases = <(TextEditingController, DateTime)>[];
  DateTime deadline = dayOnly(DateTime.now()).add(const Duration(days: 30, hours: 23, minutes: 59));

  @override
  void initState() {
    super.initState();
    phases.add((TextEditingController(), dayOnly(DateTime.now()).add(const Duration(days: 10, hours: 23, minutes: 59))));
  }

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: context.tr('پروژه جدید', 'New project'),
      action: context.tr('ثبت پروژه', 'Add project'),
      onSubmit: () async {
        if (title.text.trim().isEmpty) return;
        final ph = <ProjectPhase>[
          for (var i = 0; i < phases.length; i++)
            if (phases[i].$1.text.trim().isNotEmpty) ProjectPhase(projectId: 0, title: phases[i].$1.text.trim(), orderIndex: i, deadline: phases[i].$2),
        ];
        await ref.read(appProvider.notifier).saveProject(Project(courseId: widget.courseId, title: title.text.trim(), description: desc.text.trim(), deadline: deadline), ph);
        if (context.mounted) Navigator.pop(context);
      },
      children: [
        TextField(controller: title, decoration: InputDecoration(labelText: context.tr('عنوان پروژه', 'Project title'))),
        TextField(controller: desc, decoration: InputDecoration(labelText: context.tr('توضیحات', 'Description'))),
        DateField(label: context.tr('مهلت نهایی', 'Final deadline'), value: deadline, onChanged: (v) => setState(() => deadline = v)),
        Text(context.tr('فازها', 'Phases'), style: ts(context, 13, w: FontWeight.w700)),
        for (var i = 0; i < phases.length; i++)
          Row(children: [
            Expanded(flex: 3, child: TextField(controller: phases[i].$1, decoration: InputDecoration(labelText: context.tr('فاز ${context.n(i + 1)}', 'Phase ${i + 1}')))),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: DateField(label: context.tr('مهلت', 'Due'), value: phases[i].$2, withTime: false, onChanged: (v) => setState(() => phases[i] = (phases[i].$1, DateTime(v.year, v.month, v.day, 23, 59))))),
          ]),
        TextButton.icon(onPressed: () => setState(() => phases.add((TextEditingController(), deadline))), icon: const Icon(Icons.add_rounded), label: Text(context.tr('افزودن فاز', 'Add phase'))),
      ],
    );
  }
}

// ---------------------------------------------------------------- exam
Future<void> showExamForm(BuildContext context, {int? courseId}) => showAppSheet(context, _ExamForm(courseId: courseId));

class _ExamForm extends ConsumerStatefulWidget {
  const _ExamForm({this.courseId});
  final int? courseId;
  @override
  ConsumerState<_ExamForm> createState() => _ExamFormState();
}

class _ExamFormState extends ConsumerState<_ExamForm> {
  final title = TextEditingController();
  final room = TextEditingController();
  final topics = TextEditingController();
  late int? courseId = widget.courseId;
  ExamType type = ExamType.midterm;
  DateTime date = dayOnly(DateTime.now()).add(const Duration(days: 7, hours: 9));

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    return SheetForm(
      title: context.tr('آزمون یا کوییز جدید', 'New exam or quiz'),
      action: context.tr('ثبت آزمون', 'Add exam'),
      onSubmit: () async {
        if (title.text.trim().isEmpty || courseId == null) {
          toast(context, context.tr('درس و عنوان را وارد کنید', 'Enter course and title'));
          return;
        }
        await ref.read(appProvider.notifier).saveExam(Exam(courseId: courseId!, title: title.text.trim(), type: type, date: date, room: room.text.trim(), topics: topics.text.trim()));
        if (context.mounted) Navigator.pop(context);
      },
      children: [
        if (widget.courseId == null)
          DropdownButtonFormField<int>(
            initialValue: courseId,
            decoration: InputDecoration(labelText: context.tr('درس', 'Course')),
            items: [for (final c in d.activeCourses) DropdownMenuItem(value: c.id, child: Text(c.title))],
            onChanged: (v) => setState(() => courseId = v),
          ),
        Segmented<ExamType>(
          items: [(ExamType.quiz, context.tr('کوییز', 'Quiz')), (ExamType.midterm, context.tr('میان‌ترم', 'Midterm')), (ExamType.finalExam, context.tr('پایان‌ترم', 'Final'))],
          value: type,
          onChanged: (v) => setState(() => type = v),
        ),
        TextField(controller: title, decoration: InputDecoration(labelText: context.tr('عنوان', 'Title'))),
        DateField(label: context.tr('تاریخ و ساعت', 'Date & time'), value: date, onChanged: (v) => setState(() => date = v)),
        TextField(controller: room, decoration: InputDecoration(labelText: context.tr('مکان', 'Room'))),
        TextField(controller: topics, decoration: InputDecoration(labelText: context.tr('مباحث', 'Topics'))),
      ],
    );
  }
}

// ---------------------------------------------------------------- event
Future<void> showEventForm(BuildContext context, {Event? event, DateTime? day}) => showAppSheet(context, _EventForm(event: event, day: day));

String eventCategoryLabel(BuildContext c, EventCategory e) => switch (e) {
      EventCategory.seminar => c.tr('سمینار', 'Seminar'),
      EventCategory.workshop => c.tr('کارگاه', 'Workshop'),
      EventCategory.cultural => c.tr('فرهنگی', 'Cultural'),
      EventCategory.sport => c.tr('ورزشی', 'Sport'),
      EventCategory.personal => c.tr('شخصی', 'Personal'),
      EventCategory.other => c.tr('سایر', 'Other'),
    };

class _EventForm extends ConsumerStatefulWidget {
  const _EventForm({this.event, this.day});
  final Event? event;
  final DateTime? day;
  @override
  ConsumerState<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends ConsumerState<_EventForm> {
  late final title = TextEditingController(text: widget.event?.title);
  late final desc = TextEditingController(text: widget.event?.description);
  late final place = TextEditingController(text: widget.event?.location);
  late EventCategory cat = widget.event?.category ?? EventCategory.seminar;
  late DateTime date = widget.event?.date ?? (widget.day == null ? DateTime.now().add(const Duration(days: 1)) : DateTime(widget.day!.year, widget.day!.month, widget.day!.day, 16));
  late int? remind = widget.event?.reminderMinutes ?? 30;

  @override
  Widget build(BuildContext context) {
    return SheetForm(
      title: widget.event == null ? context.tr('رویداد جدید', 'New event') : context.tr('ویرایش رویداد', 'Edit event'),
      action: context.tr('ذخیره رویداد', 'Save event'),
      onSubmit: () async {
        if (title.text.trim().isEmpty) {
          toast(context, context.tr('عنوان را وارد کنید', 'Enter a title'));
          return;
        }
        await ref.read(appProvider.notifier).saveEvent(Event(id: widget.event?.id, title: title.text.trim(), description: desc.text.trim(),
            location: place.text.trim(), date: date, category: cat, reminderMinutes: remind));
        if (context.mounted) Navigator.pop(context);
      },
      children: [
        TextField(controller: title, decoration: InputDecoration(labelText: context.tr('عنوان', 'Title'))),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final e in EventCategory.values)
            ChoiceChip(label: Text(eventCategoryLabel(context, e)), selected: e == cat, onSelected: (_) => setState(() => cat = e)),
        ]),
        DateField(label: context.tr('تاریخ و ساعت', 'Date & time'), value: date, onChanged: (v) => setState(() => date = v)),
        TextField(controller: place, decoration: InputDecoration(labelText: context.tr('مکان', 'Location'))),
        TextField(controller: desc, maxLines: 2, decoration: InputDecoration(labelText: context.tr('توضیحات', 'Description'))),
        DropdownButtonFormField<int?>(
          initialValue: remind,
          decoration: InputDecoration(labelText: context.tr('یادآوری', 'Reminder')),
          items: [
            DropdownMenuItem(value: null, child: Text(context.tr('بدون یادآوری', 'None'))),
            for (final m in const [15, 30, 60, 1440]) DropdownMenuItem(value: m, child: Text(reminderLabel(context, m))),
          ],
          onChanged: (v) => setState(() => remind = v),
        ),
      ],
    );
  }
}

String reminderLabel(BuildContext c, int m) => m >= 1440
    ? c.tr('${c.n(m ~/ 1440)} روز قبل', '${m ~/ 1440} day before')
    : m >= 60
        ? c.tr('${c.n(m ~/ 60)} ساعت قبل', '${m ~/ 60} h before')
        : c.tr('${c.n(m)} دقیقه قبل', '$m min before');

/// Quick-add menu from the dashboard FAB.
Future<void> showQuickAdd(BuildContext context) => showAppSheet(context, Builder(builder: (c) {
      final p = c.c;
      Widget tile(IconData i, Color col, String t, Future<void> Function() go) => ListTile(
            leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: col.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)), child: Icon(i, color: col)),
            title: Text(t, style: ts(c, 14, w: FontWeight.w700)),
            onTap: () {
              Navigator.pop(c);
              go();
            },
          );
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(c.tr('ثبت سریع', 'Quick add'), style: ts(c, 17, w: FontWeight.w700)),
          const SizedBox(height: 8),
          tile(Icons.assignment_outlined, p.primary, c.tr('تمرین', 'Assignment'), () => showAssignmentForm(context)),
          tile(Icons.star_outline_rounded, p.purple, c.tr('آزمون یا کوییز', 'Exam or quiz'), () => showExamForm(context)),
          tile(Icons.event_outlined, p.secondary, c.tr('رویداد', 'Event'), () => showEventForm(context)),
          tile(Icons.schedule_rounded, p.extended, c.tr('جلسه کلاس', 'Class session'), () => showSessionForm(context)),
          tile(Icons.menu_book_outlined, p.completed, c.tr('درس', 'Course'), () => showCourseForm(context)),
        ]),
      );
    }));
