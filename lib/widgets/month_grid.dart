import 'package:material_ui/material_ui.dart';
import 'package:shamsi_date/shamsi_date.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'common.dart';

/// First day (Gregorian DateTime) of the visible month that contains [d],
/// in the Jalali calendar for Persian, Gregorian for English.
DateTime monthStart(BuildContext c, DateTime d) {
  if (c.isFa) {
    final j = Jalali.fromDateTime(d);
    return Jalali(j.year, j.month, 1).toDateTime();
  }
  return DateTime(d.year, d.month, 1);
}

DateTime addMonths(BuildContext c, DateTime first, int n) {
  if (c.isFa) {
    final j = Jalali.fromDateTime(first);
    final m = j.month - 1 + n;
    return Jalali(j.year + (m ~/ 12) - (m < 0 && m % 12 != 0 ? 1 : 0), (m % 12) + 1, 1).toDateTime();
  }
  return DateTime(first.year, first.month + n, 1);
}

int monthLength(BuildContext c, DateTime first) {
  if (c.isFa) return Jalali.fromDateTime(first).monthLength;
  return DateTime(first.year, first.month + 1, 0).day;
}

int dayNumber(BuildContext c, DateTime d) => c.isFa ? Jalali.fromDateTime(d).day : d.day;

/// Saturday-first month grid with dots for days that have items.
class MonthGrid extends StatelessWidget {
  const MonthGrid({super.key, required this.month, required this.selected, required this.onSelect, this.dots = const {}, this.weekOnly = false});
  final DateTime month; // first day of month
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final Map<DateTime, List<Color>> dots; // keyed by dayOnly
  final bool weekOnly;

  @override
  Widget build(BuildContext context) {
    final p = context.c;
    final names = context.isFa ? faWeekdaysShort : enWeekdaysShort;
    final today = dayOnly(DateTime.now());
    List<DateTime?> cells;
    if (weekOnly) {
      final s = dayOnly(selected).subtract(Duration(days: satIndex(selected)));
      cells = List.generate(7, (i) => s.add(Duration(days: i)));
    } else {
      final lead = satIndex(month);
      final len = monthLength(context, month);
      cells = [for (var i = 0; i < lead; i++) null, for (var i = 0; i < len; i++) DateTime(month.year, month.month, month.day + i)];
      while (cells.length % 7 != 0) {
        cells.add(null);
      }
    }
    return Column(children: [
      Row(children: [
        for (final n in names) Expanded(child: Center(child: Text(n, style: ts(context, 12, w: FontWeight.w700, color: p.mute)))),
      ]),
      const SizedBox(height: 6),
      for (var r = 0; r < cells.length / 7; r++)
        Row(children: [
          for (var k = 0; k < 7; k++)
            Expanded(child: _cell(context, cells[r * 7 + k], today)),
        ]),
    ]);
  }

  Widget _cell(BuildContext context, DateTime? d, DateTime today) {
    if (d == null) return const SizedBox(height: 46);
    final p = context.c;
    final sel = dayOnly(d) == dayOnly(selected);
    final isToday = dayOnly(d) == today;
    final ds = dots[dayOnly(d)] ?? const [];
    final dark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => onSelect(d),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 46,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: sel ? p.primary : (isToday ? p.primaryContainer : Colors.transparent),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text(context.n(dayNumber(context, d)), style: ts(context, 13, w: sel || isToday ? FontWeight.w700 : FontWeight.w400,
              color: sel ? (dark ? p.background : Colors.white) : (satIndex(d) == 6 ? p.overdue : p.ink))),
          const SizedBox(height: 3),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final c in ds.take(3))
              Container(width: 4, height: 4, margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(color: sel ? Colors.white : c, shape: BoxShape.circle)),
          ]),
        ]),
      ),
    );
  }
}

/// Jalali-aware date picker (Material's picker is Gregorian-only).
Future<DateTime?> pickDate(BuildContext context, DateTime initial) {
  return showDialog<DateTime>(
    context: context,
    builder: (c) {
      var month = monthStart(c, initial);
      var sel = initial;
      return StatefulBuilder(builder: (c, set) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                IconButton(onPressed: () => set(() => month = addMonths(c, month, -1)), icon: const Icon(Icons.chevron_right_rounded).flipForLtr(c)),
                Expanded(child: Center(child: Text(c.monthTitle(month), style: ts(c, 15, w: FontWeight.w700)))),
                IconButton(onPressed: () => set(() => month = addMonths(c, month, 1)), icon: const Icon(Icons.chevron_left_rounded).flipForLtr(c)),
              ]),
              const SizedBox(height: 8),
              MonthGrid(month: month, selected: sel, onSelect: (d) => set(() => sel = d)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(c), child: Text(c.tr('انصراف', 'Cancel')))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: () => Navigator.pop(c, DateTime(sel.year, sel.month, sel.day, initial.hour, initial.minute)), child: Text(c.tr('تأیید', 'OK')))),
              ]),
            ]),
          ),
        );
      });
    },
  );
}

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final d = await pickDate(context, initial);
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
    builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(alwaysUse24HourFormat: true), child: child!),
  );
  if (t == null) return d;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}

/// Tappable field that shows a date and opens the picker.
class DateField extends StatelessWidget {
  const DateField({super.key, required this.label, required this.value, required this.onChanged, this.withTime = true});
  final String label;
  final DateTime value;
  final ValueChanged<DateTime> onChanged;
  final bool withTime;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: () async {
        final d = withTime ? await pickDateTime(context, value) : await pickDate(context, value);
        if (d != null) onChanged(d);
      },
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: const Icon(Icons.calendar_month_outlined, size: 20)),
        child: Text(withTime ? context.dateTime(value) : context.shortDate(value), style: ts(context, 14)),
      ),
    );
  }
}
