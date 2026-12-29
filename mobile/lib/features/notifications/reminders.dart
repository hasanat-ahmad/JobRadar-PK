import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/links.dart';
import '../../core/time_labels.dart';
import '../jobs/domain/job.dart';
import '../jobs/domain/jobs_repository.dart';
import 'alarms.dart';

/// 10:00 two days before closing, or the day before when that has passed.
/// Null when there is nothing left to schedule. [last] is the time already
/// used for this job, so nobody is reminded twice.
DateTime? reminderTime(DateTime closes, DateTime now, {DateTime? last}) {
  final day = closes.toLocal();
  DateTime before(int days) =>
      DateTime(day.year, day.month, day.day - days, 10);
  final first = before(2), second = before(1);
  if (first.isAfter(now)) return first;
  if (last != null && !last.isAfter(now)) return null;
  // A job can close in the night, before 10:00.
  return second.isAfter(now) && second.isBefore(closes) ? second : null;
}

/// One notification for every job due at [when]. Android may allow a rarely
/// opened app a single alarm a day, so separate ones could arrive late.
Reminder reminderFor(List<Job> jobs, DateTime when) {
  String line(Job j) => '${j.title} at ${j.company}';
  final first = jobs.first;
  if (jobs.length == 1) {
    return Reminder(
      path: jobPath(first.id)!,
      title: 'Closing soon',
      body: '${line(first)} closes on ${dateLabel(first.expiresAt!)}',
      when: when,
    );
  }
  return Reminder(
    path: jobs.any((j) => j.saved) ? '/saved' : '/applied',
    title: '${jobs.length} jobs closing soon',
    body: [for (final j in jobs) '${line(j)}, ${dateLabel(j.expiresAt!)}']
        .join('\n'),
    when: when,
  );
}

/// Kept on this phone only.
class _Saved {
  final bool on, asked;
  final Map<String, DateTime> times;
  const _Saved({this.on = true, this.asked = false, this.times = const {}});

  factory _Saved.parse(String? text) {
    if (text == null) return const _Saved();
    final data = jsonDecode(text) as Map<String, dynamic>;
    return _Saved(
      on: data['on'] != false,
      asked: data['asked'] == true,
      times: {
        for (final MapEntry(:key, :value) in (data['times'] as Map).entries)
          key as String: DateTime.parse(value as String),
      },
    );
  }

  String get text => jsonEncode({
    'on': on,
    'asked': asked,
    'times': {
      for (final MapEntry(:key, :value) in times.entries)
        key: value.toUtc().toIso8601String(),
    },
  });
}

/// Keeps the phone's scheduled reminders in step with the user's saved jobs.
class Reminders {
  static const _key = 'reminders';
  final JobsRepository jobs;
  final Alarms alarms;
  final void Function(String path) onOpen;
  final FlutterSecureStorage storage;
  final DateTime Function() now;
  Reminders(
    this.jobs,
    this.alarms, {
    required this.onOpen,
    this.storage = const FlutterSecureStorage(),
    this.now = DateTime.now,
  });

  StreamSubscription<JobChange>? _changes;
  Future<void> _last = Future.value();
  Future<void>? _waiting;
  bool _ready = false, _closed = false;

  /// Opens a tapped reminder straight away. Scheduling, which may ask for
  /// permission, waits for [after].
  Future<void> start({required Future<void> after}) async {
    _changes ??= jobs.changes.listen((_) => refresh());
    try {
      final launched = await alarms.open(_open);
      if (launched != null) _open(launched);
    } catch (_) {
      return; // This device cannot schedule notifications.
    }
    await after;
    _ready = true;
    await refresh();
  }

  void _open(String path) {
    if (!_closed) onOpen(path);
  }

  /// Best effort: while offline, reminders already set stay as they are.
  Future<void> refresh() async {
    if (!_ready || _closed) return;
    try {
      await (_waiting ??= _inTurn(() {
        _waiting = null;
        return _sync();
      }));
    } catch (_) {}
  }

  Future<bool> isOn() async => (await _read()).on;

  /// Returns false when the phone blocks JobRadar's notifications.
  Future<bool> turn({required bool on}) => _inTurn(() async {
    if (!on) {
      await _cancelAll();
      await _write(const _Saved(on: false, asked: true));
      return true;
    }
    await _write(const _Saved(asked: true));
    final allowed = await alarms.allowed() || await alarms.ask();
    unawaited(refresh());
    return allowed;
  });

  /// Removes this account's reminders from the phone.
  /// A failure here must not stop someone from signing out.
  Future<void> clear() => _inTurn(() async {
    final saved = await _read();
    await _cancelAll();
    await _write(_Saved(on: saved.on, asked: saved.asked));
  }).catchError((Object _) {});

  void close() {
    _closed = true;
    _changes?.cancel();
  }

  Future<void> _sync() async {
    final saved = await _read();
    if (!saved.on) return _cancelAll();
    final wanted = await jobs.closing();
    if (_closed) return;
    final time = now();
    final times = <String, DateTime>{}, due = <DateTime, List<Job>>{};
    for (final job in wanted) {
      final last = saved.times[job.id];
      final when = reminderTime(job.expiresAt!, time, last: last);
      if (when != null) due.putIfAbsent(when, () => []).add(job);
      // A time already used stays on record, so it is not used again.
      if (when ?? last case final used?) times[job.id] = used;
    }
    for (final MapEntry(key: time, value: jobs) in due.entries) {
      await alarms.set(reminderFor(jobs, time));
    }
    // This keeps one that is due now but not shown yet.
    final keep = times.values.map(Reminder.idFor).toSet();
    for (final id in await alarms.pending()) {
      if (!keep.contains(id)) await alarms.cancel(id);
    }
    // Ask only once there is something to be reminded about.
    final ask = !saved.asked && due.isNotEmpty && !await alarms.allowed();
    await _write(_Saved(asked: saved.asked || ask, times: times));
    if (ask) await alarms.ask();
  }

  Future<void> _cancelAll() async {
    for (final id in await alarms.pending()) {
      await alarms.cancel(id);
    }
  }

  /// Runs one change at a time, in order.
  Future<T> _inTurn<T>(Future<T> Function() task) {
    final next = _last.then((_) => task());
    _last = next.then((_) {}, onError: (Object _) {});
    return next;
  }

  Future<_Saved> _read() async {
    try {
      return _Saved.parse(await storage.read(key: _key));
    } catch (_) {
      return const _Saved(); // Unreadable: start again with the defaults.
    }
  }

  Future<void> _write(_Saved value) =>
      storage.write(key: _key, value: value.text);
}
