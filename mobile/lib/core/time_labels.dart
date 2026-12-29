const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

DateTime? parseTime(Object? value) => DateTime.tryParse('$value');

/// For example "21 Dec 2026", in the phone's time zone.
String dateLabel(DateTime time) {
  final t = time.toLocal();
  return '${t.day} ${_months[t.month - 1]} ${t.year}';
}

/// For example "21 Dec 2026, 14:05".
String stamp(DateTime? time) {
  if (time == null) return 'never';
  final t = time.toLocal();
  String two(int n) => '$n'.padLeft(2, '0');
  return '${dateLabel(t)}, ${two(t.hour)}:${two(t.minute)}';
}

/// Calendar days from [now] until [time], in the phone's time zone.
int _daysUntil(DateTime time, DateTime now) {
  // UTC midnights keep every day 24 hours long across clock changes.
  DateTime day(DateTime t) => DateTime.utc(t.year, t.month, t.day);
  return day(time.toLocal()).difference(day(now.toLocal())).inDays;
}

/// For example "closes in 3 days". Null when that is over a week away, has
/// passed or is unknown.
String? closesLabel(DateTime? time, DateTime now) {
  if (time == null || !time.isAfter(now)) return null;
  return switch (_daysUntil(time, now)) {
    0 => 'closes today',
    1 => 'closes tomorrow',
    final days when days <= 7 => 'closes in $days days',
    _ => null,
  };
}

/// Compact age such as "15m", "8h" or "2d". Empty when the time is unknown.
String elapsedLabel(DateTime? time, DateTime now) {
  if (time == null) return '';
  final age = now.difference(time);
  if (age.inMinutes < 1) return 'now';
  if (age.inHours < 1) return '${age.inMinutes}m';
  if (age.inDays < 1) return '${age.inHours}h';
  return '${age.inDays}d';
}
