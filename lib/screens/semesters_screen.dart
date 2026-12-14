import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/models.dart';
import '../widgets/common.dart';
import 'forms.dart';

/// Semester management (SCR_08) + end-semester confirmation (SCR_Sup_05).
class SemestersScreen extends ConsumerWidget {
  const SemestersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final cur = d.activeSemester;
    return Scaffold(
      body: Column(children: [
        PageHeader(title: context.tr('مدیریت نیم‌سال‌ها', 'Semesters'), subtitle: context.tr('آرشیو و ترم جدید', 'Archive & new term'), back: true),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            if (cur != null)
              AppCard(
                color: p.primaryContainer,
                border: p.primary,
                radius: AppRadius.lg,
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(cur.title, style: ts(context, 16, w: FontWeight.w700, color: p.primary))),
                    Pill(context.tr('ترم جاری', 'Current'), fg: Theme.of(context).colorScheme.onPrimary, bg: p.primary),
                  ]),
                  const SizedBox(height: 4),
                  Text(context.tr('${context.n(d.activeCourses.length)} درس • ${context.n(d.activeCredits)} واحد', '${d.activeCourses.length} courses • ${d.activeCredits} credits'), style: ts(context, 12, color: p.primary)),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(backgroundColor: p.surface, minimumSize: const Size(170, 44)),
                    onPressed: () => _endSemester(context, ref, cur),
                    child: Text(context.tr('اتمام نیم‌سال', 'End semester'), style: TextStyle(color: p.primary)),
                  ),
                ]),
              )
            else
              EmptyState(icon: Icons.school_outlined, title: context.tr('ترم فعالی ندارید', 'No active semester'), subtitle: context.tr('یک نیم‌سال جدید بسازید.', 'Create a new semester.')),
            const SizedBox(height: 18),
            Text(context.tr('ترم‌های پیشین:', 'Previous semesters:'), style: ts(context, 14, w: FontWeight.w700)),
            const SizedBox(height: 10),
            if (d.archived.isEmpty) Text(context.tr('هنوز ترمی آرشیو نشده.', 'Nothing archived yet.'), style: ts(context, 12, color: p.mute)),
            for (final s in d.archived)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: AppCard(
                  padding: const EdgeInsets.all(16),
                  onTap: () => _archiveDetails(context, d, s),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.title, style: ts(context, 14, w: FontWeight.w700)),
                      Builder(builder: (context) {
                        final cr = d.courses.where((c) => c.semesterId == s.id).fold<int>(0, (a, c) => a + c.credits);
                        final gpa = s.gpa == null ? '—' : context.n(s.gpa!.toStringAsFixed(2));
                        final credits = cr == 0 ? '' : context.tr(' • ${context.n(cr)} واحد', ' • $cr credits');
                        return Text('${context.tr('معدل', 'GPA')} $gpa$credits', style: ts(context, 12, color: p.mute));
                      }),
                    ])),
                    Icon(Icons.inventory_2_outlined, color: p.mute),
                  ]),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => _newSemester(context, ref),
              icon: const Icon(Icons.add_rounded),
              label: Text(context.tr('ایجاد نیم‌سال جدید', 'New semester')),
            ),
          ]),
        ),
      ]),
    );
  }

  void _archiveDetails(BuildContext context, AppData d, Semester s) {
    final cs = d.courses.where((c) => c.semesterId == s.id).toList();
    showAppSheet(context, Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(s.title, style: ts(context, 18, w: FontWeight.w700)),
        const SizedBox(height: 8),
        if (cs.isEmpty) Text(context.tr('درسی در این ترم ثبت نشده بود.', 'No courses were recorded.'), style: ts(context, 13, color: context.c.mute)),
        for (final c in cs) ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(radius: 6, backgroundColor: Color(c.color)), title: Text(c.title), subtitle: Text('${c.code} • ${c.instructor}')),
      ]),
    ));
  }

  Future<void> _endSemester(BuildContext context, WidgetRef ref, Semester cur) async {
    final p = context.c;
    final gpa = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 56, height: 56, decoration: BoxDecoration(color: p.overdueBg, shape: BoxShape.circle, border: Border.all(color: p.overdue.withValues(alpha: .3))),
                child: Icon(Icons.warning_amber_rounded, color: p.overdue)),
            const SizedBox(height: 12),
            Text(c.tr('اتمام نیم‌سال جاری؟', 'End current semester?'), style: ts(c, 17, w: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(c.tr('دروس و نمرات این ترم در حافظه دستگاه آرشیو شده و ترم جدید آغاز می‌شود.', 'Courses and grades are archived on this device and a new term begins.'),
                style: ts(c, 12, color: p.mute), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextField(controller: gpa, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: c.tr('معدل این ترم (اختیاری)', 'Term GPA (optional)'))),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(c, false), child: Text(c.tr('انصراف', 'Cancel')))),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: p.overdue, minimumSize: const Size.fromHeight(48)), onPressed: () => Navigator.pop(c, true), child: Text(c.tr('آرشیو و شروع', 'Archive & start')))),
            ]),
          ]),
        ),
      ),
    );
    if (ok == true && context.mounted) {
      final title = await _askTitle(context);
      if (title == null) return;
      await ref.read(appProvider.notifier).archiveAndStart(title, double.tryParse(gpa.text.replaceAll('٫', '.')));
      if (context.mounted) toast(context, context.tr('ترم قبلی آرشیو شد و ترم جدید آغاز شد', 'Archived. New semester started'));
    }
  }

  Future<String?> _askTitle(BuildContext context) {
    final t = TextEditingController(text: context.tr('نیم‌سال دوم ۱۴۰۵-۱۴۰۶', 'Spring 2027'));
    return showAppSheet<String>(context, Builder(builder: (c) => SheetForm(
      title: c.tr('نام نیم‌سال جدید', 'New semester name'),
      action: c.tr('شروع ترم', 'Start semester'),
      onSubmit: () => Navigator.pop(c, t.text.trim().isEmpty ? null : t.text.trim()),
      children: [TextField(controller: t, decoration: InputDecoration(labelText: c.tr('عنوان', 'Title')))],
    )));
  }

  Future<void> _newSemester(BuildContext context, WidgetRef ref) async {
    final cur = ref.read(appProvider).activeSemester;
    if (cur != null) return _endSemester(context, ref, cur);
    final title = await _askTitle(context);
    if (title != null) await ref.read(appProvider.notifier).createSemester(title);
  }
}

