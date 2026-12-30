import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

/// One notification to show at a set time. There is at most one a day.
class Reminder {
  /// The page to open when tapped.
  final String path;
  final String title, body;
  final DateTime when;
  const Reminder({
    required this.path,
    required this.title,
    required this.body,
    required this.when,
  });

  int get id => idFor(when);

  /// The day as a number, such as 20270108.
  static int idFor(DateTime when) {
    final day = when.toLocal();
    return day.year * 10000 + day.month * 100 + day.day;
  }
}

/// Notifications the phone schedules and shows by itself, without a server.
abstract interface class Alarms {
  /// Prepares the phone. Returns the page of the reminder that started the app, once;
  /// later taps go to [onTap].
  Future<String?> open(void Function(String path) onTap);
  Future<bool> allowed();
  Future<bool> ask();

  /// Replaces any reminder already set for the same day.
  Future<void> set(Reminder reminder);
  Future<Set<int>> pending();
  Future<void> cancel(int id);
}

class PhoneAlarms implements Alarms {
  final _plugin = FlutterLocalNotificationsPlugin();

  /// Android reports one tap twice, as the launch and as a tap, when it had
  /// closed the app in the background.
  final _opened = <int?>{};

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation();
  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation();

  @override
  Future<String?> open(void Function(String path) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        if (_opened.add(r.id) && r.payload != null) onTap(r.payload!);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final tapped = launch?.didNotificationLaunchApp == true
        ? launch!.notificationResponse
        : null;
    return tapped != null && _opened.add(tapped.id) ? tapped.payload : null;
  }

  @override
  Future<bool> allowed() async =>
      await _android?.areNotificationsEnabled() ??
      (await _ios?.checkPermissions())?.isEnabled ??
      false;

  @override
  Future<bool> ask() async =>
      await _android?.requestNotificationsPermission() ??
      await _ios?.requestPermissions(alert: true, sound: true) ??
      false;

  @override
  Future<void> set(Reminder reminder) => _plugin.zonedSchedule(
    id: reminder.id,
    scheduledDate: tz.TZDateTime.from(reminder.when, tz.UTC),
    title: reminder.title,
    body: reminder.body,
    payload: reminder.path,
    // Android may be up to an hour late, but needs no exact-alarm permission.
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'closing',
        'Job reminders',
        channelDescription: 'Closing dates and applications to follow up',
        importance: Importance.high,
        priority: Priority.high,
        // Job hunting is private; hide the details on a locked phone.
        visibility: NotificationVisibility.private,
        styleInformation: BigTextStyleInformation(reminder.body),
      ),
      iOS: const DarwinNotificationDetails(),
    ),
  );

  @override
  Future<Set<int>> pending() async => {
    for (final r in await _plugin.pendingNotificationRequests()) r.id,
  };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);
}
