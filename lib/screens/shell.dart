import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme.dart';
import '../widgets/common.dart';
import 'calendar_screen.dart';
import 'courses_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'timetable_screen.dart';

final tabProvider = NotifierProvider<TabController2, int>(TabController2.new);

class TabController2 extends Notifier<int> {
  @override
  int build() => 0;
  void go(int i) => state = i;
}

/// Bottom navigation with 5 destinations (Navigation Architecture page).
class Shell extends ConsumerWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabProvider);
    final p = context.c;
    final items = [
      (Icons.home_outlined, Icons.home_rounded, context.tr('خانه', 'Home')),
      (Icons.calendar_view_week_outlined, Icons.calendar_view_week_rounded, context.tr('برنامه', 'Timetable')),
      (Icons.menu_book_outlined, Icons.menu_book_rounded, context.tr('دروس', 'Courses')),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, context.tr('تقویم', 'Calendar')),
      (Icons.person_outline_rounded, Icons.person_rounded, context.tr('پروفایل', 'Profile')),
    ];
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(tabProvider.notifier).go(0);
      },
      child: Scaffold(
        body: IndexedStack(index: tab, children: const [HomeScreen(), TimetableScreen(), CoursesScreen(), CalendarScreen(), ProfileScreen()]),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.outline))),
          padding: EdgeInsets.fromLTRB(6, 6, 6, 6 + MediaQuery.paddingOf(context).bottom),
          child: Row(children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == tab,
                  button: true,
                  label: items[i].$3,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => ref.read(tabProvider.notifier).go(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      height: 58,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(color: i == tab ? p.primaryContainer : Colors.transparent, borderRadius: BorderRadius.circular(12)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(i == tab ? items[i].$2 : items[i].$1, color: i == tab ? p.primary : p.mute, size: 22),
                        const SizedBox(height: 3),
                        Text(items[i].$3, style: ts(context, 10, w: i == tab ? FontWeight.w700 : FontWeight.w400, color: i == tab ? p.primary : p.mute)),
                      ]),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
