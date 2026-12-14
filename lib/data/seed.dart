import 'database.dart';
import 'models.dart';

/// Sample data so the app is usable on first launch (the brief allows mock data).
/// Dates are relative to today so the dashboard always has something to show.
Future<void> seedDatabase(AppDatabase db, {required bool fa}) async {
  String t(String f, String e) => fa ? f : e;
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  DateTime at(int days, int h, [int m = 0]) => today.add(Duration(days: days, hours: h, minutes: m));
  final satIdx = (now.weekday + 1) % 7;

  await db.insert(Semester.table, Semester(title: t('نیم‌سال اول ۱۴۰۴', 'Fall 2025'), startDate: at(-450, 0), endDate: at(-330, 0), isArchived: true, gpa: 17.90).toRow());
  await db.insert(Semester.table, Semester(title: t('نیم‌سال دوم ۱۴۰۴', 'Spring 2026'), startDate: at(-300, 0), endDate: at(-190, 0), isArchived: true, gpa: 18.20).toRow());
  final sem = await db.insert(Semester.table, Semester(title: t('نیم‌سال اول ۱۴۰۵-۱۴۰۶', 'Fall 2026'), startDate: at(-80, 0), endDate: at(40, 0)).toRow());

  Future<int> course(String tf, String te, String code, String inf, String ine, int credits, int color, String room, String topicF, String topicE) =>
      db.insert(Course.table, Course(semesterId: sem, title: t(tf, te), code: code, instructor: t(inf, ine), credits: credits, color: color, room: room, topic: t(topicF, topicE)).toRow());

  final ds = await course('ساختمان داده‌ها', 'Data Structures', 'CE204', 'دکتر محمدی', 'Dr. Mohammadi', 4, 0xFF2563EB, '102', 'درخت متعادل AVL', 'Balanced AVL trees');
  final os = await course('سیستم‌های عامل', 'Operating Systems', 'CE424', 'دکتر حسینی', 'Dr. Hosseini', 4, 0xFF0D9488, '204', 'زمان‌بندی پردازه‌ها', 'Process scheduling');
  final dbc = await course('پایگاه داده‌ها', 'Database Systems', 'CE384', 'دکتر کریمی', 'Dr. Karimi', 3, 0xFF7C3AED, '301', 'نرمال‌سازی', 'Normalization');
  final net = await course('شبکه‌های کامپیوتری', 'Computer Networks', 'CE443', 'مهندس اکبری', 'Eng. Akbari', 4, 0xFFD97706, '105', 'لایه انتقال', 'Transport layer');
  final web = await course('طراحی وب', 'Web Design', 'CE419', 'دکتر رضایی', 'Dr. Rezaei', 3, 0xFFDB2777, '210', 'CSS Grid', 'CSS Grid');

  Future<void> sess(int c, int day, String s, String e, String room) =>
      db.insert(Session.table, Session(courseId: c, day: day, start: s, end: e, room: room).toRow());
  await sess(ds, 0, '08:00', '10:00', '102');
  await sess(ds, 2, '08:00', '10:00', '102');
  await sess(os, 2, '13:30', '15:30', '204');
  await sess(os, 4, '13:30', '15:30', '204');
  await sess(dbc, 1, '10:00', '12:00', '301');
  await sess(dbc, 3, '10:00', '12:00', '301');
  await sess(net, 3, '14:00', '16:00', '105');
  await sess(web, 1, '15:30', '17:00', '210');
  // Make sure today always has a class in the demo data.
  if (satIdx == 5 || satIdx == 6) {
    await sess(ds, satIdx, '09:00', '10:30', '102');
    await sess(web, satIdx, '11:00', '12:30', '210');
  } else {
    await sess(web, satIdx, '17:30', '19:00', '210');
  }

  Future<int> asg(int c, String tf, String te, int assignedAgo, DateTime due,
      {DateTime? ext, String? note, bool done = false, List<List<Object>> items = const []}) async {
    final id = await db.insert(Assignment.table, Assignment(courseId: c, title: t(tf, te),
        description: t('حل تمرین‌ها و ارسال فایل PDF در سامانه درس.', 'Solve the problems and upload a PDF to the course site.'),
        assignedAt: at(-assignedAgo, 9), originalDue: due, extendedDue: ext, extensionNote: note, isCompleted: done).toRow());
    for (final it in items) {
      await db.insert(ChecklistItem.table, ChecklistItem(assignmentId: id, title: it[0] as String, done: it[1] as bool).toRow());
    }
    return id;
  }

  await asg(ds, 'تمرین ۳: درخت جستجو و AVL', 'Assignment #3: AVL Trees', 8, at(2, 23, 59), ext: at(5, 23, 59),
      note: t('هماهنگی با استاد جهت تکمیل پیاده‌سازی', 'Agreed with the instructor to finish the implementation'), items: [
    [t('سوال ۱: درج و حذف در AVL', 'Q1: Insert & delete in AVL'), true],
    [t('سوال ۲: پیمایش', 'Q2: Traversals'), true],
    [t('سوال ۳: چرخش‌های درخت', 'Q3: Tree rotations'), false],
  ]);
  await asg(ds, 'تمرین ۲: پشته و صف', 'Assignment #2: Stacks & Queues', 30, at(-15, 23, 59), done: true, items: [
    [t('پیاده‌سازی پشته', 'Stack implementation'), true], [t('صف حلقوی', 'Circular queue'), true]]);
  await asg(os, 'تمرین ۲: زمان‌بندی CPU', 'Assignment #2: CPU Scheduling', 5, at(1, 23, 59), items: [
    [t('الگوریتم FCFS', 'FCFS'), true], [t('الگوریتم Round Robin', 'Round Robin'), false], [t('مقایسه نتایج', 'Compare results'), false]]);
  await asg(net, 'تمرین ۳: سوکت‌نویسی', 'Assignment #3: Socket programming', 4, at(6, 23, 59), items: [
    [t('سرور TCP', 'TCP server'), false], [t('کلاینت', 'Client'), false]]);
  await asg(web, 'تمرین ۳: طراحی وب', 'Assignment #3: Web layout', 10, at(-1, 23, 59), items: [
    [t('صفحه اصلی', 'Landing page'), true], [t('نسخه موبایل', 'Mobile version'), false]]);

  Future<void> proj(int c, String tf, String te, int days, List<List<Object>> phases) async {
    final pid = await db.insert(Project.table, Project(courseId: c, title: t(tf, te), description: t('پروژه گروهی ترم', 'Term group project'), deadline: at(days, 23, 59)).toRow());
    var i = 0;
    for (final ph in phases) {
      final phid = await db.insert(ProjectPhase.table, ProjectPhase(projectId: pid, title: ph[0] as String, orderIndex: i, deadline: at(ph[1] as int, 23, 59)).toRow());
      for (final task in (ph[2] as List)) {
        final tk = task as List;
        await db.insert(ProjectTask.table, ProjectTask(phaseId: phid, title: tk[0] as String, done: tk[1] as bool).toRow());
      }
      i++;
    }
  }

  await proj(ds, 'پروژه: موتور جستجو', 'Project: Search engine', 30, [
    [t('فاز ۱: ساختار جستجو', 'Phase 1: Search structure'), 3, [[t('طراحی Trie', 'Design the trie'), true], [t('پیاده‌سازی درج', 'Insert'), false]]],
    [t('فاز ۲: رتبه‌بندی', 'Phase 2: Ranking'), 17, [[t('محاسبه TF-IDF', 'TF-IDF'), false]]],
    [t('فاز ۳: رابط کاربری', 'Phase 3: UI'), 30, [[t('صفحه نتایج', 'Results page'), false]]],
  ]);
  await proj(dbc, 'پروژه: سامانه کتابخانه', 'Project: Library system', 21, [
    [t('فاز ۱: نمودار ER', 'Phase 1: ER diagram'), -5, [[t('موجودیت‌ها', 'Entities'), true], [t('روابط', 'Relations'), true]]],
    [t('فاز ۲: پیاده‌سازی SQL', 'Phase 2: SQL'), 9, [[t('جداول', 'Tables'), true], [t('کوئری‌ها', 'Queries'), false]]],
  ]);

  await db.insert(Exam.table, Exam(courseId: os, title: t('میان‌ترم سیستم‌های عامل', 'OS Midterm'), type: ExamType.midterm, date: at(5, 10), room: t('تالار ۲', 'Hall 2'), topics: t('فصل ۱ تا ۵', 'Chapters 1–5'), readiness: 1).toRow());
  await db.insert(Exam.table, Exam(courseId: ds, title: t('کوییز ۲: درخت‌ها', 'Quiz 2: Trees'), type: ExamType.quiz, date: at(3, 8), room: '102', topics: t('درخت دودویی و AVL', 'BST and AVL')).toRow());
  await db.insert(Exam.table, Exam(courseId: dbc, title: t('میان‌ترم پایگاه داده', 'Database Midterm'), type: ExamType.midterm, date: at(12, 9), room: t('تالار ۱', 'Hall 1'), topics: t('جبر رابطه‌ای، SQL', 'Relational algebra, SQL'), readiness: 2).toRow());
  await db.insert(Exam.table, Exam(courseId: net, title: t('پایان‌ترم شبکه', 'Networks Final'), type: ExamType.finalExam, date: at(38, 15), room: t('تالار ۳', 'Hall 3'), topics: t('کل مباحث', 'All topics')).toRow());

  await db.insert(Event.table, Event(title: t('سمینار هوش مصنوعی', 'AI Seminar'), description: t('ارائه درباره مدل‌های زبانی', 'Talk on language models'), location: t('آمفی‌تئاتر مرکزی', 'Main amphitheatre'), date: at(2, 16), category: EventCategory.seminar, reminderMinutes: 60).toRow());
  await db.insert(Event.table, Event(title: t('کارگاه Flutter', 'Flutter workshop'), location: t('سایت دانشکده', 'Faculty lab'), date: at(4, 14), category: EventCategory.workshop, reminderMinutes: 30).toRow());
  await db.insert(Event.table, Event(title: t('فوتبال با هم‌کلاسی‌ها', 'Football with classmates'), location: t('زمین چمن', 'Sports field'), date: at(0, 18), category: EventCategory.sport).toRow());
  await db.insert(Event.table, Event(title: t('شب فیلم انجمن علمی', 'Movie night'), location: t('سالن جابر', 'Jaber hall'), date: at(9, 19), category: EventCategory.cultural).toRow());
}
