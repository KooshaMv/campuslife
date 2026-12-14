import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database.dart';
import 'models.dart';
import 'seed.dart';

/// Set in main() once the SQLite file is open.
final databaseProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('database not opened'));

/// Immutable in-memory snapshot of the database, rebuilt after every write.
class AppData {
  final List<Semester> semesters;
  final List<Course> courses;
  final List<Session> sessions;
  final List<Assignment> assignments;
  final List<ChecklistItem> checklist;
  final List<Project> projects;
  final List<ProjectPhase> phases;
  final List<ProjectTask> tasks;
  final List<Exam> exams;
  final List<Event> events;
  final bool loaded;

  const AppData({
    this.semesters = const [], this.courses = const [], this.sessions = const [], this.assignments = const [],
    this.checklist = const [], this.projects = const [], this.phases = const [], this.tasks = const [],
    this.exams = const [], this.events = const [], this.loaded = false,
  });

  Semester? get activeSemester {
    for (final s in semesters.reversed) {
      if (!s.isArchived) return s;
    }
    return null;
  }

  List<Semester> get archived => semesters.where((s) => s.isArchived).toList().reversed.toList();

  /// Courses of the active semester only.
  List<Course> get activeCourses => courses.where((c) => c.semesterId == activeSemester?.id).toList();
  Set<int> get _activeIds => activeCourses.map((c) => c.id!).toSet();

  Course? course(int id) => courses.where((c) => c.id == id).firstOrNull;
  int get activeCredits => activeCourses.fold(0, (a, c) => a + c.credits);

  List<Session> get activeSessions => sessions.where((s) => _activeIds.contains(s.courseId)).toList();
  List<Session> sessionsOn(int day) =>
      activeSessions.where((s) => s.day == day).toList()..sort((a, b) => a.start.compareTo(b.start));
  List<Session> sessionsOf(int courseId) => sessions.where((s) => s.courseId == courseId).toList()..sort((a, b) => a.day.compareTo(b.day));

  List<Assignment> get activeAssignments => assignments.where((a) => _activeIds.contains(a.courseId)).toList();
  List<Assignment> assignmentsOf(int courseId) => assignments.where((a) => a.courseId == courseId).toList()..sort((a, b) => a.due.compareTo(b.due));
  List<ChecklistItem> itemsOf(int assignmentId) => checklist.where((i) => i.assignmentId == assignmentId).toList();

  /// Open assignments sorted by effective due date.
  List<Assignment> get openAssignments =>
      activeAssignments.where((a) => !a.isCompleted).toList()..sort((a, b) => a.due.compareTo(b.due));

  TaskStatus statusOf(Assignment a, [DateTime? now]) {
    if (a.isCompleted) return TaskStatus.completed;
    if (a.due.isBefore(now ?? DateTime.now())) return TaskStatus.overdue;
    if (a.extendedDue != null) return TaskStatus.extended;
    final items = itemsOf(a.id!);
    if (items.any((i) => i.done)) return TaskStatus.inProgress;
    return TaskStatus.notStarted;
  }

  double progressOf(Assignment a) {
    final items = itemsOf(a.id!);
    if (a.isCompleted) return 1;
    if (items.isEmpty) return 0;
    return items.where((i) => i.done).length / items.length;
  }

  List<Project> projectsOf(int courseId) => projects.where((p) => p.courseId == courseId).toList();
  List<Project> get activeProjects => projects.where((p) => _activeIds.contains(p.courseId)).toList();
  List<ProjectPhase> phasesOf(int projectId) =>
      phases.where((p) => p.projectId == projectId).toList()..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
  List<ProjectTask> tasksOf(int phaseId) => tasks.where((t) => t.phaseId == phaseId).toList();
  bool phaseDone(ProjectPhase p) {
    final t = tasksOf(p.id!);
    return t.isNotEmpty && t.every((x) => x.done);
  }

  double projectProgress(Project p) {
    final all = phasesOf(p.id!).expand((ph) => tasksOf(ph.id!)).toList();
    if (all.isEmpty) return 0;
    return all.where((t) => t.done).length / all.length;
  }

  List<Exam> examsOf(int courseId) => exams.where((e) => e.courseId == courseId).toList()..sort((a, b) => a.date.compareTo(b.date));
  List<Exam> get upcomingExams {
    final now = DateTime.now();
    return exams.where((e) => _activeIds.contains(e.courseId) && e.date.isAfter(now)).toList()..sort((a, b) => a.date.compareTo(b.date));
  }

  List<Event> get sortedEvents => [...events]..sort((a, b) => a.date.compareTo(b.date));
}

/// One dated item shown in the calendar and in search.
enum AgendaKind { classSession, assignment, phase, exam, event }

class AgendaItem {
  final AgendaKind kind;
  final DateTime at;
  final String title, subtitle;
  final int color;
  final Object ref;
  const AgendaItem(this.kind, this.at, this.title, this.subtitle, this.color, this.ref);
}

extension AgendaX on AppData {
  /// Everything dated on [day] (classes come from the weekly timetable).
  List<AgendaItem> agendaOn(DateTime day, {bool includeClasses = true}) {
    bool same(DateTime d) => d.year == day.year && d.month == day.month && d.day == day.day;
    final out = <AgendaItem>[];
    if (includeClasses && activeSemester != null) {
      final sat = (day.weekday + 1) % 7;
      for (final s in sessionsOn(sat)) {
        final c = course(s.courseId);
        if (c == null) continue;
        final p = s.start.split(':');
        out.add(AgendaItem(AgendaKind.classSession, DateTime(day.year, day.month, day.day, int.parse(p[0]), int.parse(p[1])), c.title, s.room ?? '', c.color, s));
      }
    }
    for (final a in activeAssignments.where((a) => same(a.due))) {
      final c = course(a.courseId);
      out.add(AgendaItem(AgendaKind.assignment, a.due, a.title, c?.title ?? '', 0xFFD97706, a));
    }
    for (final ph in phases.where((p) => same(p.deadline))) {
      final pr = projects.where((p) => p.id == ph.projectId).firstOrNull;
      if (pr == null || !_activeIds.contains(pr.courseId)) continue;
      out.add(AgendaItem(AgendaKind.phase, ph.deadline, ph.title, pr.title, 0xFF7C3AED, ph));
    }
    for (final e in exams.where((e) => same(e.date) && _activeIds.contains(e.courseId))) {
      out.add(AgendaItem(AgendaKind.exam, e.date, e.title, e.room ?? '', 0xFFDC2626, e));
    }
    for (final e in events.where((e) => same(e.date))) {
      out.add(AgendaItem(AgendaKind.event, e.date, e.title, e.location ?? '', 0xFF0D9488, e));
    }
    out.sort((a, b) => a.at.compareTo(b.at));
    return out;
  }
}

final appProvider = NotifierProvider<AppController, AppData>(AppController.new);

class AppController extends Notifier<AppData> {
  AppDatabase get _db => ref.read(databaseProvider);

  @override
  AppData build() {
    Future.microtask(reload);
    return const AppData();
  }

  Future<void> reload() async {
    final d = _db;
    state = AppData(
      semesters: (await d.all(Semester.table)).map(Semester.fromRow).toList(),
      courses: (await d.all(Course.table)).map(Course.fromRow).toList(),
      sessions: (await d.all(Session.table)).map(Session.fromRow).toList(),
      assignments: (await d.all(Assignment.table)).map(Assignment.fromRow).toList(),
      checklist: (await d.all(ChecklistItem.table)).map(ChecklistItem.fromRow).toList(),
      projects: (await d.all(Project.table)).map(Project.fromRow).toList(),
      phases: (await d.all(ProjectPhase.table)).map(ProjectPhase.fromRow).toList(),
      tasks: (await d.all(ProjectTask.table)).map(ProjectTask.fromRow).toList(),
      exams: (await d.all(Exam.table)).map(Exam.fromRow).toList(),
      events: (await d.all(Event.table)).map(Event.fromRow).toList(),
      loaded: true,
    );
  }

  Future<void> seedIfEmpty({required bool fa}) async {
    if (await _db.isEmpty) {
      await seedDatabase(_db, fa: fa);
      await reload();
    }
  }

  Future<int> _ins(String t, Map<String, Object?> r) async {
    final id = await _db.insert(t, r);
    await reload();
    return id;
  }

  Future<void> _upd(String t, Map<String, Object?> r) async {
    await _db.update(t, r);
    await reload();
  }

  Future<void> _del(String t, int id) async {
    await _db.delete(t, id);
    await reload();
  }

  // Courses & timetable
  Future<int> saveCourse(Course c) => c.id == null ? _ins(Course.table, c.toRow()) : _upd(Course.table, c.toRow()).then((_) => c.id!);
  Future<void> deleteCourse(int id) => _del(Course.table, id);
  Future<void> saveSession(Session s) => s.id == null ? _ins(Session.table, s.toRow()) : _upd(Session.table, s.toRow());
  Future<void> deleteSession(int id) => _del(Session.table, id);

  /// Sessions on the same day whose times overlap [s].
  List<Session> conflictsOf(Session s) => state.sessionsOn(s.day).where((o) =>
      o.id != s.id && _overlap(o.start, o.end, s.start, s.end)).toList();
  static bool _overlap(String a1, String a2, String b1, String b2) => a1.compareTo(b2) < 0 && b1.compareTo(a2) < 0;

  // Assignments
  Future<int> saveAssignment(Assignment a, {List<String> checklist = const []}) async {
    if (a.id != null) {
      await _upd(Assignment.table, a.toRow());
      return a.id!;
    }
    final id = await _db.insert(Assignment.table, a.toRow());
    for (final t in checklist.where((t) => t.trim().isNotEmpty)) {
      await _db.insert(ChecklistItem.table, ChecklistItem(assignmentId: id, title: t.trim()).toRow());
    }
    await reload();
    return id;
  }

  Future<void> deleteAssignment(int id) => _del(Assignment.table, id);
  Future<void> toggleAssignment(Assignment a) => _upd(Assignment.table, a.copyWith(isCompleted: !a.isCompleted).toRow());
  Future<void> toggleChecklist(ChecklistItem i) =>
      _upd(ChecklistItem.table, ChecklistItem(id: i.id, assignmentId: i.assignmentId, title: i.title, done: !i.done).toRow());
  Future<void> addChecklist(int assignmentId, String title) => _ins(ChecklistItem.table, ChecklistItem(assignmentId: assignmentId, title: title).toRow());

  /// Keeps the original due date; stores the new one beside it (product rule 9.2).
  Future<void> extendDeadline(Assignment a, DateTime newDue, String? note) =>
      _upd(Assignment.table, a.copyWith(extendedDue: newDue, extensionNote: note).toRow());

  // Projects
  Future<void> saveProject(Project p, List<ProjectPhase> phases) async {
    final pid = await _db.insert(Project.table, p.toRow());
    for (final ph in phases) {
      await _db.insert(ProjectPhase.table, ProjectPhase(projectId: pid, title: ph.title, orderIndex: ph.orderIndex, deadline: ph.deadline).toRow());
    }
    await reload();
  }

  Future<void> deleteProject(int id) => _del(Project.table, id);
  Future<void> toggleTask(ProjectTask t) => _upd(ProjectTask.table, ProjectTask(id: t.id, phaseId: t.phaseId, title: t.title, done: !t.done).toRow());
  Future<void> addTask(int phaseId, String title) => _ins(ProjectTask.table, ProjectTask(phaseId: phaseId, title: title).toRow());

  // Exams & events
  Future<void> saveExam(Exam e) => e.id == null ? _ins(Exam.table, e.toRow()) : _upd(Exam.table, e.toRow());
  Future<void> deleteExam(int id) => _del(Exam.table, id);
  Future<void> saveEvent(Event e) => e.id == null ? _ins(Event.table, e.toRow()) : _upd(Event.table, e.toRow());
  Future<void> deleteEvent(int id) => _del(Event.table, id);

  // Semesters (rule 8): archive the current one and start an empty one.
  Future<void> archiveAndStart(String newTitle, double? gpa) async {
    final cur = state.activeSemester;
    if (cur != null) await _db.update(Semester.table, cur.copyWith(isArchived: true, gpa: gpa).toRow());
    final now = DateTime.now();
    await _db.insert(Semester.table, Semester(title: newTitle, startDate: now, endDate: now.add(const Duration(days: 120))).toRow());
    await reload();
  }

  Future<void> createSemester(String title) async {
    final now = DateTime.now();
    if (state.activeSemester == null) {
      await _ins(Semester.table, Semester(title: title, startDate: now, endDate: now.add(const Duration(days: 120))).toRow());
    } else {
      await archiveAndStart(title, null);
    }
  }

  // Backup & restore
  Future<String> exportJson() async => const JsonEncoder.withIndent('  ').convert({
        'app': 'CampusLife', 'version': 1, 'exportedAt': DateTime.now().toIso8601String(), 'tables': await _db.export(),
      });

  Future<void> importJson(String text) async {
    final data = jsonDecode(text) as Map<String, dynamic>;
    final tables = data['tables'] as Map<String, dynamic>?;
    if (data['app'] != 'CampusLife' || tables == null) throw const FormatException('not a CampusLife backup');
    await _db.restore(tables);
    await reload();
  }
}

/// Global search over courses, assignments, projects, exams, events.
class SearchHit {
  final String kind, title, subtitle;
  final Object ref;
  const SearchHit(this.kind, this.title, this.subtitle, this.ref);
}

List<SearchHit> searchAll(AppData d, String q) {
  final s = q.trim().toLowerCase();
  if (s.isEmpty) return const [];
  bool m(String? x) => x != null && x.toLowerCase().contains(s);
  final out = <SearchHit>[];
  for (final c in d.activeCourses.where((c) => m(c.title) || m(c.code) || m(c.instructor))) {
    out.add(SearchHit('course', c.title, '${c.code} • ${c.instructor}', c));
  }
  for (final a in d.activeAssignments.where((a) => m(a.title) || m(a.description))) {
    out.add(SearchHit('assignment', a.title, d.course(a.courseId)?.title ?? '', a));
  }
  for (final p in d.activeProjects) {
    if (m(p.title)) out.add(SearchHit('project', p.title, d.course(p.courseId)?.title ?? '', p));
    for (final ph in d.phasesOf(p.id!).where((ph) => m(ph.title))) {
      out.add(SearchHit('project', ph.title, p.title, p));
    }
  }
  for (final e in d.exams.where((e) => m(e.title) || m(e.topics))) {
    out.add(SearchHit('exam', e.title, d.course(e.courseId)?.title ?? '', e));
  }
  for (final e in d.events.where((e) => m(e.title) || m(e.location))) {
    out.add(SearchHit('event', e.title, e.location ?? '', e));
  }
  return out;
}

Color courseColor(int v) => Color(v);
