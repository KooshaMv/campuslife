import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/settings.dart';
import '../widgets/common.dart';
import 'data_screen.dart';
import 'forms.dart';
import 'semesters_screen.dart';

/// Profile & settings (SCR_06).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final d = ref.watch(appProvider);
    final ctl = ref.read(settingsProvider.notifier);
    final p = context.c;
    final archived = d.archived.where((x) => x.gpa != null).toList();
    final gpa = archived.isEmpty ? null : archived.map((x) => x.gpa!).reduce((a, b) => a + b) / archived.length;

    Widget row({required IconData icon, required String title, String? value, Widget? trailing, VoidCallback? onTap, Color? iconColor}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: onTap,
            child: Row(children: [
              Icon(icon, color: iconColor ?? p.primary, size: 24),
              const SizedBox(width: 12),
              Expanded(child: Text(title, style: ts(context, 14, w: FontWeight.w700))),
              if (value != null) Text(value, style: ts(context, 12, color: p.mute)),
              ?trailing,
              if (onTap != null && trailing == null) ...[const SizedBox(width: 4), Icon(Icons.chevron_left_rounded, color: p.mute).flipForLtr(context)],
            ]),
          ),
        );

    return Scaffold(
      body: Column(children: [
        PageHeader(title: context.tr('پروفایل دانشجو', 'Student Profile'), subtitle: context.tr('حساب کاربری و تنظیمات', 'Account & settings')),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppCard(
              padding: const EdgeInsets.all(18),
              radius: AppRadius.lg,
              onTap: () => _editProfile(context, ref),
              child: Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.studentName.isEmpty ? context.tr('نام خود را وارد کنید', 'Tap to add your name') : s.studentName, style: ts(context, 17, w: FontWeight.w700)),
                  Text('${s.major.isEmpty ? context.tr('رشته تحصیلی', 'Major') : s.major} • ${context.tr('معدل', 'GPA')} ${gpa == null ? '—' : context.n(gpa.toStringAsFixed(2))}', style: ts(context, 12, color: p.mute)),
                  if (s.faculty.isNotEmpty) Text(s.faculty, style: ts(context, 12, color: p.mute)),
                  Text(context.tr('شماره دانشجویی: ${context.n(s.studentNumber.isEmpty ? '—' : s.studentNumber)}', 'Student no.: ${s.studentNumber.isEmpty ? '—' : s.studentNumber}'),
                      style: ts(context, 12, w: FontWeight.w700, color: p.primary)),
                ])),
                Container(width: 64, height: 64, decoration: BoxDecoration(color: p.primaryContainer, shape: BoxShape.circle), child: Icon(Icons.person_outline_rounded, color: p.primary, size: 30)),
              ]),
            ),
            const SizedBox(height: 14),
            row(
              icon: Icons.dark_mode_outlined,
              title: context.tr('پوسته', 'Theme'),
              trailing: Segmented<ThemeMode>(
                items: [(ThemeMode.light, context.tr('روشن', 'Light')), (ThemeMode.dark, context.tr('تاریک', 'Dark')), (ThemeMode.system, context.tr('سیستم', 'System'))],
                value: s.themeMode,
                onChanged: ctl.setTheme,
              ),
            ),
            row(icon: Icons.menu_book_outlined, title: context.tr('مدیریت نیم‌سال', 'Semesters'), value: d.activeSemester?.title ?? context.tr('بدون ترم فعال', 'No active term'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SemestersScreen()))),
            row(icon: Icons.language_rounded, title: context.tr('زبان و تقویم', 'Language & calendar'), value: s.isFa ? 'فارسی • شمسی' : 'English • Gregorian',
                onTap: () => ctl.setLocale(s.isFa ? 'en' : 'fa')),
            row(icon: Icons.storage_rounded, title: context.tr('پشتیبان‌گیری', 'Backup'), value: context.tr('پشتیبان و بازیابی', 'Export & restore'),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DataScreen()))),
            row(icon: Icons.notifications_none_rounded, title: context.tr('اعلان‌ها و یادآوری', 'Reminders'),
                trailing: Switch(value: s.notifications, onChanged: ctl.setNotifications)),
            if (s.notifications)
              row(
                icon: Icons.alarm_rounded,
                title: context.tr('زمان پیش‌فرض یادآوری', 'Default reminder'),
                trailing: DropdownButton<int>(
                  value: s.reminderMinutes,
                  underline: const SizedBox(),
                  items: [for (final m in const [15, 30, 60, 1440]) DropdownMenuItem(value: m, child: Text(reminderLabel(context, m), style: ts(context, 12)))],
                  onChanged: (v) => ctl.setReminder(v!),
                ),
              ),
            Padding(padding: const EdgeInsets.only(top: 6, bottom: 10), child: Text(context.tr('امنیت و ورود', 'Security'), style: ts(context, 13, w: FontWeight.w700, color: p.mute))),
            row(
              icon: Icons.lock_outline_rounded,
              title: context.tr('ورود با رمز', 'PIN lock'),
              trailing: _toggle(context, s.hasPin, (v) => v ? _setPin(context, ref) : ctl.clearPin()),
            ),
            row(
              icon: Icons.fingerprint_rounded,
              iconColor: p.secondary,
              title: context.tr('ورود با اثر انگشت', 'Fingerprint'),
              trailing: _toggle(context, s.biometric, (v) async {
                if (!v) return ctl.setBiometric(false);
                if (!s.hasPin) {
                  toast(context, context.tr('ابتدا رمز ورود را فعال کنید', 'Set a PIN first'));
                  return;
                }
                final reason = context.tr('فعال‌سازی ورود با اثر انگشت', 'Enable fingerprint unlock');
                try {
                  final auth = LocalAuthentication();
                  final ok = await auth.isDeviceSupported() && await auth.authenticate(localizedReason: reason);
                  if (ok) ctl.setBiometric(true);
                } catch (_) {
                  if (context.mounted) toast(context, context.tr('اثر انگشت در دسترس نیست', 'Biometrics unavailable'));
                }
              }),
            ),
            const SizedBox(height: 10),
            Center(child: Text('CampusLife v1.0.0 • ${context.tr('همه داده‌ها روی گوشی ذخیره می‌شوند', 'All data stays on this phone')}', style: ts(context, 11, color: p.mute))),
          ]),
        ),
      ]),
    );
  }

  Widget _toggle(BuildContext context, bool v, ValueChanged<bool> on) => Row(mainAxisSize: MainAxisSize.min, children: [
        Text(v ? context.tr('فعال', 'On') : context.tr('غیرفعال', 'Off'), style: ts(context, 12, w: FontWeight.w700, color: v ? context.c.primary : context.c.mute)),
        const SizedBox(width: 6),
        Switch(value: v, onChanged: on),
      ]);

  void _editProfile(BuildContext context, WidgetRef ref) {
    final s = ref.read(settingsProvider);
    final name = TextEditingController(text: s.studentName);
    final major = TextEditingController(text: s.major);
    final faculty = TextEditingController(text: s.faculty);
    final number = TextEditingController(text: s.studentNumber);
    showAppSheet(context, SheetForm(
      title: context.tr('اطلاعات دانشجو', 'Student info'),
      action: context.tr('ذخیره', 'Save'),
      onSubmit: () {
        ref.read(settingsProvider.notifier).setProfile(name: name.text.trim(), major: major.text.trim(), faculty: faculty.text.trim(), number: number.text.trim());
        Navigator.pop(context);
      },
      children: [
        TextField(controller: name, decoration: InputDecoration(labelText: context.tr('نام و نام خانوادگی', 'Full name'))),
        TextField(controller: major, decoration: InputDecoration(labelText: context.tr('رشته', 'Major'))),
        TextField(controller: faculty, decoration: InputDecoration(labelText: context.tr('دانشکده (اختیاری)', 'Faculty (optional)'))),
        TextField(controller: number, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.tr('شماره دانشجویی (اختیاری)', 'Student number (optional)'))),
      ],
    ));
  }

  void _setPin(BuildContext context, WidgetRef ref) {
    final a = TextEditingController();
    final b = TextEditingController();
    showAppSheet(context, SheetForm(
      title: context.tr('تنظیم رمز ۴ رقمی', 'Set a 4-digit PIN'),
      action: context.tr('ذخیره رمز', 'Save PIN'),
      onSubmit: () {
        if (!RegExp(r'^\d{4}$').hasMatch(a.text) || a.text != b.text) {
          toast(context, context.tr('رمز باید ۴ رقم و یکسان باشد', 'PINs must be 4 digits and match'));
          return;
        }
        ref.read(settingsProvider.notifier).setPin(a.text);
        ref.read(unlockedProvider.notifier).unlock();
        Navigator.pop(context);
        toast(context, context.tr('رمز ورود فعال شد', 'PIN lock is on'));
      },
      children: [
        TextField(controller: a, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.tr('رمز', 'PIN'))),
        TextField(controller: b, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: context.tr('تکرار رمز', 'Repeat PIN'))),
      ],
    ));
  }
}
