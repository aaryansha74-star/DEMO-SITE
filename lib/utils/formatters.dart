import 'dart:math';

import '../models/user_role.dart';

const List<String> kMonthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const List<String> kMonthShort = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatCalendarDate([DateTime? d]) {
  final dt = d ?? DateTime.now();
  return '${dt.day} ${kMonthShort[dt.month - 1]} ${dt.year}';
}

String formatMonthYear([DateTime? d]) {
  final dt = d ?? DateTime.now();
  return '${kMonthNames[dt.month - 1]} ${dt.year}';
}

({int monthIndex, String monthName, String shortMonth, int year})
    parseMonthYear(String? monthStr, [DateTime? ref]) {
  final now = ref ?? DateTime.now();
  final match = RegExp(r'^([A-Za-z]+)\s+(\d{4})$')
      .firstMatch((monthStr ?? '').trim());
  if (match != null) {
    final token = match.group(1)!.toLowerCase();
    final idx = kMonthNames.indexWhere((n) =>
        n.toLowerCase() == token ||
        (token.length >= 3 &&
            n.substring(0, 3).toLowerCase() == token.substring(0, 3)));
    final year = int.tryParse(match.group(2)!);
    if (idx >= 0 && year != null) {
      return (
        monthIndex: idx,
        monthName: kMonthNames[idx],
        shortMonth: kMonthShort[idx],
        year: year,
      );
    }
  }
  final idx = now.month - 1;
  return (
    monthIndex: idx,
    monthName: kMonthNames[idx],
    shortMonth: kMonthShort[idx],
    year: now.year,
  );
}

int daysInCalendarMonth(int year, int monthIndex) {
  return DateTime(year, monthIndex + 2, 0).day;
}

List<String> getRecentCalendarMonths({
  String? selectedMonth,
  Iterable<String> feeMonths = const [],
  int count = 4,
  DateTime? ref,
}) {
  final now = ref ?? DateTime.now();
  final list = <String>[];
  for (var i = 0; i < count; i++) {
    list.add(formatMonthYear(DateTime(now.year, now.month - i, 1)));
  }
  if (selectedMonth != null &&
      selectedMonth.isNotEmpty &&
      !list.contains(selectedMonth)) {
    list.add(selectedMonth);
  }
  for (final m in feeMonths) {
    if (m.isNotEmpty && !list.contains(m)) list.add(m);
  }
  return list;
}

String formatDueDateForMonth(int? dueDay, String monthStr) {
  final parsed = parseMonthYear(monthStr);
  final maxDay = min(28, daysInCalendarMonth(parsed.year, parsed.monthIndex));
  final d = (dueDay ?? 5).clamp(1, maxDay);
  return '$d ${parsed.shortMonth}';
}

String formatFeeDueDateFull(String? dueDate, String? monthStr, int? fallbackDay) {
  final parsed = parseMonthYear(monthStr ?? formatMonthYear());
  final maxDay = daysInCalendarMonth(parsed.year, parsed.monthIndex);
  final match = RegExp(r'^\d+').firstMatch((dueDate ?? '').trim());
  final rawDay = match != null ? int.tryParse(match.group(0)!) : null;
  final d = (rawDay ?? fallbackDay ?? 5).clamp(1, maxDay);
  return '$d ${parsed.shortMonth} ${parsed.year}';
}

String formatOrdinal(int n) {
  final mod100 = n % 100;
  if (mod100 >= 11 && mod100 <= 13) return '${n}th';
  return switch (n % 10) {
    1 => '${n}st',
    2 => '${n}nd',
    3 => '${n}rd',
    _ => '${n}th',
  };
}

DateTime getFeeDueDateObj(int? dueDay, String monthStr) {
  final parsed = parseMonthYear(monthStr);
  final maxDay = min(28, daysInCalendarMonth(parsed.year, parsed.monthIndex));
  final d = (dueDay ?? 5).clamp(1, maxDay);
  return DateTime(parsed.year, parsed.monthIndex + 1, d, 23, 59, 59, 999);
}

FeeStatus computePendingOrOverdue(int? dueDay, String monthStr, [DateTime? now]) {
  final ref = now ?? DateTime.now();
  return ref.isAfter(getFeeDueDateObj(dueDay, monthStr))
      ? FeeStatus.overdue
      : FeeStatus.pending;
}

String fmtINR(num n) {
  final val = n.round();
  final neg = val < 0;
  final s = val.abs().toString();
  if (s.length <= 3) return '${neg ? '-' : ''}₹$s';
  final last3 = s.substring(s.length - 3);
  final rest = s.substring(0, s.length - 3);
  final buf = StringBuffer();
  for (var i = 0; i < rest.length; i++) {
    final posFromRight = rest.length - i;
    if (i > 0 && posFromRight % 2 == 0) buf.write(',');
    buf.write(rest[i]);
  }
  return '${neg ? '-' : ''}₹${buf.toString()},$last3';
}

int parseINR(String? str) {
  final digits = (str ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  return int.tryParse(digits) ?? 0;
}

String initials(String? name) {
  final parts = (name ?? 'BP')
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .take(2)
      .map((s) => s[0].toUpperCase())
      .join();
  return parts.isEmpty ? 'BP' : parts;
}

String makeReceiptId([DateTime? ref]) {
  final dt = ref ?? DateTime.now();
  final rng = Random.secure();
  final token = List.generate(
    4,
    (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join().toUpperCase();
  return 'RCP-${dt.year}-$token';
}

String makeCode() {
  const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  final rng = Random.secure();
  final buf = StringBuffer('SKY-');
  for (var i = 0; i < 8; i++) {
    buf.write(alphabet[rng.nextInt(alphabet.length)]);
  }
  return buf.toString();
}

String makeUsername(String? name, Iterable<String> existingUsernames) {
  final cleaned = (name ?? 'parent')
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z\s]'), '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((e) => e.isNotEmpty)
      .take(2)
      .join();
  final base = cleaned.isEmpty ? 'parent' : cleaned;
  final taken = existingUsernames.map((e) => e.toLowerCase()).toSet();
  if (!taken.contains(base)) return base;
  var i = 2;
  while (taken.contains('$base$i')) {
    i++;
  }
  return '$base$i';
}

String formatIndianPhone(String digits) {
  final clean = digits.replaceAll(RegExp(r'\D'), '');
  if (clean.length == 10) {
    return '+91 ${clean.substring(0, 5)} ${clean.substring(5)}';
  }
  if (clean.startsWith('91') && clean.length == 12) {
    final d = clean.substring(2);
    return '+91 ${d.substring(0, 5)} ${d.substring(5)}';
  }
  return clean.isEmpty ? '' : '+$clean';
}

String csvCell(Object? v) {
  final s = '${v ?? ''}';
  final safe = RegExp(r'^[=+\-@\t\r]').hasMatch(s) ? "'$s" : s;
  return '"${safe.replaceAll('"', '""')}"';
}
