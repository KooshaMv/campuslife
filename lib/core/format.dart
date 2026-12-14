import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';

const _faDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

/// Persian digits for every Latin digit in [s].
String faNum(String s) => s.replaceAllMapped(RegExp(r'[0-9]'), (m) => _faDigits[int.parse(m[0]!)]);

const jalaliMonths = ['فروردین', 'اردیبهشت', 'خرداد', 'تیر', 'مرداد', 'شهریور', 'مهر', 'آبان', 'آذر', 'دی', 'بهمن', 'اسفند'];

/// Week starts on Saturday (index 0) as in Iranian universities.
const faWeekdays = ['شنبه', 'یکشنبه', 'دوشنبه', 'سه‌شنبه', 'چهارشنبه', 'پنجشنبه', 'جمعه'];
const faWeekdaysShort = ['ش', 'ی', 'د', 'س', 'چ', 'پ', 'ج'];
const faWeekdayTabs = ['شنبه', '۱شنبه', '۲شنبه', '۳شنبه', '۴شنبه', '۵شنبه', 'جمعه'];
const enWeekdays = ['Saturday', 'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];
const enWeekdaysShort = ['Sa', 'Su', 'Mo', 'Tu', 'We', 'Th', 'Fr'];
const enWeekdayTabs = ['Sat', 'Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

/// Saturday-based weekday index (0 = Saturday ... 6 = Friday).
int satIndex(DateTime d) => (d.weekday + 1) % 7;

DateTime dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);
int daysBetween(DateTime from, DateTime to) => dayOnly(to).difference(dayOnly(from)).inDays;

extension FormatX on BuildContext {
  bool get isFa => Localizations.localeOf(this).languageCode == 'fa';

  /// Localised number / any string containing digits.
  String n(Object v) => isFa ? faNum('$v') : '$v';

  String weekday(int satIdx) => isFa ? faWeekdays[satIdx] : enWeekdays[satIdx];

  /// "دوشنبه ۱۹ آبان ۱۴۰۵" / "Mon, Nov 9, 2026"
  String longDate(DateTime d) {
    if (isFa) {
      final j = Jalali.fromDateTime(d);
      return faNum('${faWeekdays[satIndex(d)]} ${j.day} ${jalaliMonths[j.month - 1]} ${j.year}');
    }
    return DateFormat('EEE, MMM d, y').format(d);
  }

  /// "۲۵ آبان" / "Nov 15"
  String shortDate(DateTime d) {
    if (isFa) {
      final j = Jalali.fromDateTime(d);
      return faNum('${j.day} ${jalaliMonths[j.month - 1]}');
    }
    return DateFormat('MMM d').format(d);
  }

  String time(DateTime d) => n(DateFormat('HH:mm').format(d));

  String dateTime(DateTime d) => '${shortDate(d)} • ${time(d)}';

  String monthTitle(DateTime d) {
    if (isFa) {
      final j = Jalali.fromDateTime(d);
      return faNum('${jalaliMonths[j.month - 1]} ${j.year}');
    }
    return DateFormat('MMMM y').format(d);
  }

  /// "۵ روز مانده", "فردا", "امروز", "۲ روز گذشته"
  String relativeDays(DateTime target, {DateTime? now}) {
    final d = daysBetween(now ?? DateTime.now(), target);
    if (isFa) {
      if (d == 0) return 'امروز';
      if (d == 1) return 'فردا';
      if (d == -1) return 'دیروز';
      return d > 0 ? faNum('$d روز مانده') : faNum('${-d} روز گذشته');
    }
    if (d == 0) return 'Today';
    if (d == 1) return 'Tomorrow';
    if (d == -1) return 'Yesterday';
    return d > 0 ? '$d days left' : '${-d} days ago';
  }
}

/// "08:30" <-> minutes since midnight.
int hm(String s) {
  final p = s.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

String hmStr(int minutes) => '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';
