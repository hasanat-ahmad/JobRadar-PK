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

/// Compact age such as "15m", "8h" or "2d". Empty when the time is unknown.
String elapsedLabel(DateTime? time, DateTime now) {
  if (time == null) return '';
  final age = now.difference(time);
  if (age.inMinutes < 1) return 'now';
  if (age.inHours < 1) return '${age.inMinutes}m';
  if (age.inDays < 1) return '${age.inHours}h';
  return '${age.inDays}d';
}
