/// Entities follow DATABASE_SCHEMA.md (semesters, courses, timetable_sessions, assignments,
/// checklist_items, projects, project_phases, project_tasks, exams, events).
/// Dates are stored as epoch milliseconds (Gregorian) and shown as Jalali in Persian.
library;

DateTime _d(Object? v) => DateTime.fromMillisecondsSinceEpoch(v as int);
DateTime? _dn(Object? v) => v == null ? null : DateTime.fromMillisecondsSinceEpoch(v as int);
bool _b(Object? v) => v == 1 || v == true;

enum TaskStatus { notStarted, inProgress, completed, overdue, extended }

class Semester {
  final int? id;
  final String title;
  final DateTime startDate, endDate;
  final bool isArchived;
  final double? gpa;
  const Semester({this.id, required this.title, required this.startDate, required this.endDate, this.isArchived = false, this.gpa});
  static const table = 'semesters';
  Map<String, Object?> toRow() => {
        'id': id, 'title': title, 'start_date': startDate.millisecondsSinceEpoch,
        'end_date': endDate.millisecondsSinceEpoch, 'is_archived': isArchived ? 1 : 0, 'gpa': gpa,
      };
  factory Semester.fromRow(Map<String, Object?> r) => Semester(
        id: r['id'] as int, title: r['title'] as String, startDate: _d(r['start_date']),
        endDate: _d(r['end_date']), isArchived: _b(r['is_archived']), gpa: (r['gpa'] as num?)?.toDouble());
  Semester copyWith({bool? isArchived, double? gpa}) =>
      Semester(id: id, title: title, startDate: startDate, endDate: endDate, isArchived: isArchived ?? this.isArchived, gpa: gpa ?? this.gpa);
}

class Course {
  final int? id;
  final int semesterId;
  final String title, code, instructor;
  final int credits;
  final int color;
  final String? room, topic;
  const Course({this.id, required this.semesterId, required this.title, required this.code, required this.instructor,
      this.credits = 3, required this.color, this.room, this.topic});
  static const table = 'courses';
  Map<String, Object?> toRow() => {
        'id': id, 'semester_id': semesterId, 'title': title, 'code': code, 'instructor': instructor,
        'credits': credits, 'color': color, 'room': room, 'topic': topic,
      };
  factory Course.fromRow(Map<String, Object?> r) => Course(
        id: r['id'] as int, semesterId: r['semester_id'] as int, title: r['title'] as String, code: r['code'] as String,
        instructor: r['instructor'] as String, credits: r['credits'] as int, color: r['color'] as int,
        room: r['room'] as String?, topic: r['topic'] as String?);
}

class Session {
  final int? id;
  final int courseId;
  final int day; // 0 = Saturday ... 6 = Friday
  final String start, end; // HH:mm
  final String? room;
  const Session({this.id, required this.courseId, required this.day, required this.start, required this.end, this.room});
  static const table = 'timetable_sessions';
  Map<String, Object?> toRow() => {'id': id, 'course_id': courseId, 'day': day, 'start_time': start, 'end_time': end, 'room': room};
  factory Session.fromRow(Map<String, Object?> r) => Session(
        id: r['id'] as int, courseId: r['course_id'] as int, day: r['day'] as int,
        start: r['start_time'] as String, end: r['end_time'] as String, room: r['room'] as String?);
}

class Assignment {
  final int? id;
  final int courseId;
  final String title;
  final String? description;
  final DateTime assignedAt, originalDue;
  final DateTime? extendedDue;
  final String? extensionNote;
  final bool isCompleted;
  const Assignment({this.id, required this.courseId, required this.title, this.description, required this.assignedAt,
      required this.originalDue, this.extendedDue, this.extensionNote, this.isCompleted = false});
  static const table = 'assignments';
  DateTime get due => extendedDue ?? originalDue;
  Map<String, Object?> toRow() => {
        'id': id, 'course_id': courseId, 'title': title, 'description': description,
        'assigned_at': assignedAt.millisecondsSinceEpoch, 'original_due': originalDue.millisecondsSinceEpoch,
        'extended_due': extendedDue?.millisecondsSinceEpoch, 'extension_note': extensionNote, 'is_completed': isCompleted ? 1 : 0,
      };
  factory Assignment.fromRow(Map<String, Object?> r) => Assignment(
        id: r['id'] as int, courseId: r['course_id'] as int, title: r['title'] as String,
        description: r['description'] as String?, assignedAt: _d(r['assigned_at']), originalDue: _d(r['original_due']),
        extendedDue: _dn(r['extended_due']), extensionNote: r['extension_note'] as String?, isCompleted: _b(r['is_completed']));
  Assignment copyWith({bool? isCompleted, DateTime? extendedDue, String? extensionNote}) => Assignment(
      id: id, courseId: courseId, title: title, description: description, assignedAt: assignedAt, originalDue: originalDue,
      extendedDue: extendedDue ?? this.extendedDue, extensionNote: extensionNote ?? this.extensionNote,
      isCompleted: isCompleted ?? this.isCompleted);
}

class ChecklistItem {
  final int? id;
  final int assignmentId;
  final String title;
  final bool done;
  const ChecklistItem({this.id, required this.assignmentId, required this.title, this.done = false});
  static const table = 'checklist_items';
  Map<String, Object?> toRow() => {'id': id, 'assignment_id': assignmentId, 'title': title, 'done': done ? 1 : 0};
  factory ChecklistItem.fromRow(Map<String, Object?> r) =>
      ChecklistItem(id: r['id'] as int, assignmentId: r['assignment_id'] as int, title: r['title'] as String, done: _b(r['done']));
}

class Project {
  final int? id;
  final int courseId;
  final String title;
  final String? description;
  final DateTime deadline;
  const Project({this.id, required this.courseId, required this.title, this.description, required this.deadline});
  static const table = 'projects';
  Map<String, Object?> toRow() => {'id': id, 'course_id': courseId, 'title': title, 'description': description, 'deadline': deadline.millisecondsSinceEpoch};
  factory Project.fromRow(Map<String, Object?> r) => Project(id: r['id'] as int, courseId: r['course_id'] as int,
      title: r['title'] as String, description: r['description'] as String?, deadline: _d(r['deadline']));
}

class ProjectPhase {
  final int? id;
  final int projectId;
  final String title;
  final int orderIndex;
  final DateTime deadline;
  const ProjectPhase({this.id, required this.projectId, required this.title, required this.orderIndex, required this.deadline});
  static const table = 'project_phases';
  Map<String, Object?> toRow() => {'id': id, 'project_id': projectId, 'title': title, 'order_index': orderIndex, 'deadline': deadline.millisecondsSinceEpoch};
  factory ProjectPhase.fromRow(Map<String, Object?> r) => ProjectPhase(id: r['id'] as int, projectId: r['project_id'] as int,
      title: r['title'] as String, orderIndex: r['order_index'] as int, deadline: _d(r['deadline']));
}

class ProjectTask {
  final int? id;
  final int phaseId;
  final String title;
  final bool done;
  const ProjectTask({this.id, required this.phaseId, required this.title, this.done = false});
  static const table = 'project_tasks';
  Map<String, Object?> toRow() => {'id': id, 'phase_id': phaseId, 'title': title, 'done': done ? 1 : 0};
  factory ProjectTask.fromRow(Map<String, Object?> r) =>
      ProjectTask(id: r['id'] as int, phaseId: r['phase_id'] as int, title: r['title'] as String, done: _b(r['done']));
}

enum ExamType { quiz, midterm, finalExam }

/// 0 not ready, 1 reviewing, 2 ready
class Exam {
  final int? id;
  final int courseId;
  final String title;
  final ExamType type;
  final DateTime date;
  final String? room, topics;
  final int readiness;
  const Exam({this.id, required this.courseId, required this.title, required this.type, required this.date, this.room, this.topics, this.readiness = 0});
  static const table = 'exams';
  Map<String, Object?> toRow() => {
        'id': id, 'course_id': courseId, 'title': title, 'type': type.index, 'exam_date': date.millisecondsSinceEpoch,
        'room': room, 'topics': topics, 'readiness': readiness,
      };
  factory Exam.fromRow(Map<String, Object?> r) => Exam(id: r['id'] as int, courseId: r['course_id'] as int, title: r['title'] as String,
      type: ExamType.values[r['type'] as int], date: _d(r['exam_date']), room: r['room'] as String?, topics: r['topics'] as String?,
      readiness: r['readiness'] as int);
  Exam copyWith({int? readiness}) =>
      Exam(id: id, courseId: courseId, title: title, type: type, date: date, room: room, topics: topics, readiness: readiness ?? this.readiness);
}

enum EventCategory { seminar, workshop, cultural, sport, personal, other }

class Event {
  final int? id;
  final String title;
  final String? description, location;
  final DateTime date;
  final EventCategory category;
  final int? reminderMinutes;
  const Event({this.id, required this.title, this.description, this.location, required this.date, this.category = EventCategory.other, this.reminderMinutes});
  static const table = 'events';
  Map<String, Object?> toRow() => {
        'id': id, 'title': title, 'description': description, 'location': location, 'event_date': date.millisecondsSinceEpoch,
        'category': category.index, 'reminder_minutes': reminderMinutes,
      };
  factory Event.fromRow(Map<String, Object?> r) => Event(id: r['id'] as int, title: r['title'] as String,
      description: r['description'] as String?, location: r['location'] as String?, date: _d(r['event_date']),
      category: EventCategory.values[r['category'] as int], reminderMinutes: r['reminder_minutes'] as int?);
}
