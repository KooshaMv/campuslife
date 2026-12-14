import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/settings.dart';
import '../widgets/common.dart';

/// Data management (SCR_09): storage status, JSON export, JSON restore.
class DataScreen extends ConsumerStatefulWidget {
  const DataScreen({super.key});
  @override
  ConsumerState<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends ConsumerState<DataScreen> {
  bool busy = false;

  Future<void> _export() async {
    setState(() => busy = true);
    try {
      final json = await ref.read(appProvider.notifier).exportJson();
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}/campuslife-backup-${DateTime.now().toIso8601String().substring(0, 10)}.json');
      await f.writeAsString(json);
      ref.read(settingsProvider.notifier).addLog(mounted ? context.tr('پشتیبان‌گیری موفق', 'Backup created') : 'Backup');
      await SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: 'application/json')], subject: 'CampusLife backup'));
    } catch (e) {
      if (mounted) toast(context, context.tr('خطا در ساخت فایل پشتیبان', 'Could not create the backup'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _import() async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['json']);
    final path = picked?.files.single.path;
    if (path == null || !mounted) return;
    final ok = await confirm(context, title: context.tr('بازیابی اطلاعات؟', 'Restore data?'),
        body: context.tr('همه داده‌های فعلی با محتوای فایل جایگزین می‌شوند.', 'All current data will be replaced by the file.'), ok: context.tr('بازیابی', 'Restore'), danger: true);
    if (!ok) return;
    try {
      await ref.read(appProvider.notifier).importJson(await File(path).readAsString());
      if (mounted) toast(context, context.tr('اطلاعات بازیابی شد', 'Data restored'));
    } catch (_) {
      if (mounted) toast(context, context.tr('فایل پشتیبان معتبر نیست', 'Not a valid CampusLife backup'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(appProvider);
    final p = context.c;
    final total = d.activeAssignments.length;
    return Scaffold(
      body: Column(children: [
        PageHeader(title: context.tr('مدیریت داده‌ها', 'Data management'), subtitle: context.tr('ذخیره‌سازی آفلاین', 'Offline storage'), back: true),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              color: p.secondaryContainer,
              border: p.secondary,
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                Icon(Icons.storage_rounded, color: p.secondary, size: 30),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('حریم خصوصی محلی', 'Local privacy'), style: ts(context, 14, w: FontWeight.w700, color: p.secondary)),
                  Text(context.tr('تمام داده‌ها روی گوشی شما ذخیره می‌شوند.', 'All data is stored on your phone.'), style: ts(context, 12, color: p.ink)),
                ])),
              ]),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(context.tr('وضعیت حافظه:', 'Storage:'), style: ts(context, 14, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(context.tr('${context.n(d.semesters.length)} نیم‌سال • ${context.n(d.activeCourses.length)} درس • ${context.n(total)} تمرین • ${context.n(d.events.length)} رویداد',
                    '${d.semesters.length} semesters • ${d.activeCourses.length} courses • $total assignments • ${d.events.length} events'), style: ts(context, 12, color: p.mute)),
              ]),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(context.tr('خروجی پشتیبان:', 'Export backup:'), style: ts(context, 14, w: FontWeight.w700)),
                const SizedBox(height: 10),
                FilledButton.icon(onPressed: busy ? null : _export, icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download_rounded),
                    label: Text(context.tr('دریافت فایل JSON', 'Export JSON file'))),
              ]),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(context.tr('بازیابی اطلاعات:', 'Restore:'), style: ts(context, 14, w: FontWeight.w700)),
                const SizedBox(height: 10),
                OutlinedButton.icon(onPressed: _import, icon: const Icon(Icons.upload_file_rounded), label: Text(context.tr('انتخاب فایل JSON', 'Choose JSON file'))),
              ]),
            ),
            const SizedBox(height: 16),
            Text(context.tr('آخرین به‌روزرسانی: ${context.longDate(DateTime.now())}', 'Updated: ${context.longDate(DateTime.now())}'), style: ts(context, 11, color: p.mute), textAlign: TextAlign.center),
          ]),
        ),
      ]),
    );
  }
}
