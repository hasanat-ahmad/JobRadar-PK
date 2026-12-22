import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../jobs/domain/jobs.dart';

class Push {
  final SupabaseClient db;
  final void Function(String, bool) notify;
  Push(this.db, this.notify);
  static bool get configured =>
      Platform.isAndroid && const bool.fromEnvironment('FCM_ENABLED');
  final subscriptions = <StreamSubscription>[];
  String? current;
  Future<void>? opening;
  Future<void> changes = Future.value();
  bool closed = false;

  Future<void> persist(String token) {
    final next = changes.then((_) => register(token));
    changes = next.catchError((Object _) {});
    return next;
  }

  Future<void> register(String token) async {
    if (closed ||
        db.auth.currentUser == null ||
        token.length < 20 ||
        token.length > 4096) {
      throw StateError('Invalid registration');
    }
    await db.from('device_tokens').upsert({
      'user_id': db.auth.currentUser!.id,
      'platform': 'android',
      'token': token,
      'last_seen_at': DateTime.now().toUtc().toIso8601String(),
    });
    if (current != null && current != token) {
      await db.from('device_tokens').delete().eq('token', current!);
    }
    current = token;
  }

  void handle(RemoteMessage m, bool foreground) {
    final path = jobPath(m.data['job_id']);
    if (path != null && db.auth.currentSession?.isExpired == false) {
      notify(path, foreground);
    }
  }

  Future<void> enable() => opening ??= start().whenComplete(() {
    opening = null;
  });

  Future<void> start() async {
    if (!configured || subscriptions.isNotEmpty) return;
    closed = false;
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: String.fromEnvironment("FIREBASE_API_KEY"),
          appId: String.fromEnvironment("FIREBASE_APP_ID"),
          messagingSenderId: String.fromEnvironment("FIREBASE_SENDER"),
          projectId: String.fromEnvironment("FIREBASE_PROJECT"),
        ),
      );
    }
    final f = FirebaseMessaging.instance;
    if ((await f.requestPermission()).authorizationStatus !=
        AuthorizationStatus.authorized) {
      throw StateError('Permission required');
    }
    // Our v1 sender targets registration tokens. Do not mix these with FIDs.
    // ignore: deprecated_member_use
    final token = await f.getToken().timeout(const Duration(seconds: 20));
    if (token == null || closed) throw StateError('No registration');
    await persist(token);
    if (closed) return;
    subscriptions.add(
      // ignore: deprecated_member_use
      f.onTokenRefresh.listen(
        (token) => persist(token).catchError((Object _) {
          notify('', true);
        }),
      ),
    );
    subscriptions.add(
      FirebaseMessaging.onMessage.listen((m) => handle(m, true)),
    );
    subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((m) => handle(m, false)),
    );

    final first = await f.getInitialMessage();
    if (first != null) handle(first, false);
  }

  void close() {
    closed = true;
    for (final s in subscriptions) {
      s.cancel();
    }
    subscriptions.clear();
  }

  Future<void> revoke() async {
    close();
    await changes;
    if (current != null) {
      await db.from('device_tokens').delete().eq('token', current!);
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
      current = null;
    }
  }
}
