import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../data/app_state.dart';
import '../data/settings.dart';
import '../widgets/common.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int step = 0;

  Future<void> _finish() async {
    final fa = ref.read(settingsProvider).isFa;
    await ref.read(appProvider.notifier).seedIfEmpty(fa: fa);
    ref.read(settingsProvider.notifier).finishOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(.06, 0), end: Offset.zero).animate(a), child: c)),
          child: step == 0 ? _welcome(context) : _prefs(context),
        ),
      ),
    );
  }

  Widget _welcome(BuildContext context) {
    final p = context.c;
    return Padding(
      key: const ValueKey(0),
      padding: const EdgeInsets.all(24),
      child: Column(children: [
        const SizedBox(height: 40),
        Container(width: 130, height: 130, decoration: BoxDecoration(color: p.primaryContainer, shape: BoxShape.circle),
            child: Icon(Icons.menu_book_rounded, size: 40, color: p.primary)),
        const SizedBox(height: 28),
        Text(context.tr('کمپس‌لایف', 'CampusLife'), style: ts(context, 26, w: FontWeight.w700)),
        const SizedBox(height: 14),
        Text(context.tr('مدیریت آفلاین زندگی دانشگاهی', 'Your offline academic life manager'),
            style: ts(context, 15, w: FontWeight.w700, color: p.primary), textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text(context.tr('کلاس‌ها، تکالیف، پروژه‌ها و امتحانات خود را بدون نیاز به اینترنت مدیریت کنید.',
                'Manage classes, assignments, projects and exams without an internet connection.'),
            style: ts(context, 13, color: p.mute, height: 1.6), textAlign: TextAlign.center),
        const Spacer(),
        _dots(0),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => setState(() => step = 1), child: Text(context.tr('شروع', 'Get started'))),
        const SizedBox(height: 8),
        TextButton(onPressed: _finish, child: Text(context.tr('ورود بدون تنظیمات', 'Skip setup'), style: ts(context, 13, w: FontWeight.w700))),
      ]),
    );
  }

  Widget _dots(int i) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var k = 0; k < 2; k++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: k == i ? 22 : 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(color: k == i ? context.c.primary : context.c.outline, borderRadius: BorderRadius.circular(4)),
          ),
      ]);

  Widget _prefs(BuildContext context) {
    final p = context.c;
    final s = ref.watch(settingsProvider);
    final ctl = ref.read(settingsProvider.notifier);
    return ListView(
      key: const ValueKey(1),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 12),
        Text(context.tr('زبان و پوسته', 'Language & theme'), style: ts(context, 22, w: FontWeight.w700)),
        const SizedBox(height: 4),
        Text(context.tr('زبان و ظاهر برنامه را انتخاب کنید.', 'Choose the language and look of the app.'), style: ts(context, 13, color: p.mute)),
        const SizedBox(height: 20),
        _lang(context, 'fa', 'فارسی', 'تقویم شمسی • راست‌چین', s.isFa, () => ctl.setLocale('fa')),
        const SizedBox(height: 12),
        _lang(context, 'en', 'English', 'Gregorian Calendar • LTR', !s.isFa, () => ctl.setLocale('en')),
        const SizedBox(height: 24),
        Text(context.tr('پوسته برنامه:', 'App theme:'), style: ts(context, 14, w: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(children: [
          _theme(context, ThemeMode.light, Icons.light_mode_outlined, context.tr('روشن', 'Light'), s.themeMode, ctl),
          const SizedBox(width: 10),
          _theme(context, ThemeMode.dark, Icons.dark_mode_rounded, context.tr('تاریک', 'Dark'), s.themeMode, ctl),
          const SizedBox(width: 10),
          _theme(context, ThemeMode.system, Icons.desktop_windows_outlined, context.tr('سیستم', 'System'), s.themeMode, ctl),
        ]),
        const SizedBox(height: 24),
        _dots(1),
        const SizedBox(height: 16),
        FilledButton(onPressed: _finish, child: Text(context.tr('شروع استفاده', 'Start using CampusLife'))),
      ],
    );
  }

  Widget _lang(BuildContext context, String code, String title, String sub, bool on, VoidCallback tap) {
    final p = context.c;
    return Material(
      color: on ? p.primaryContainer : p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: on ? p.primary : p.outline, width: on ? 1.5 : 1)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: tap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Directionality(
            textDirection: code == 'fa' ? TextDirection.rtl : TextDirection.ltr,
            child: Row(children: [
              Icon(on ? Icons.check_circle_outline_rounded : Icons.radio_button_unchecked_rounded, color: on ? p.primary : p.outline, size: 26),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: ts(context, 15, w: FontWeight.w700, color: on ? p.primary : p.ink)),
                Text(sub, style: ts(context, 11, color: p.mute)),
              ])),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _theme(BuildContext context, ThemeMode m, IconData icon, String label, ThemeMode cur, SettingsController ctl) {
    final p = context.c;
    final on = m == cur;
    return Expanded(
      child: GestureDetector(
        onTap: () => ctl.setTheme(m),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 90,
          decoration: BoxDecoration(
            color: on ? const Color(0xFF111827) : p.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: on ? p.primary : p.outline, width: on ? 1.5 : 1),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: on ? const Color(0xFF8AB4F8) : p.primary),
            const SizedBox(height: 6),
            Text(label, style: ts(context, 13, w: FontWeight.w700, color: on ? Colors.white : p.ink)),
          ]),
        ),
      ),
    );
  }
}
