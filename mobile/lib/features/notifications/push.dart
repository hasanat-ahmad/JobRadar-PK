import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../jobs/domain/jobs.dart';

class Push {
  final SupabaseClient db;
  final void Function(String, bool) notify;
  Push(this.db, this.notify);
  static const configured = bool.fromEnvironment('FCM_ENABLED');
  final subscriptions = <StreamSubscription>[];
  String? current;
  Future<void> register(String token) async {
    if (db.auth.currentUser == null) return;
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

  Future<void> enable() async {
    if (!configured || subscriptions.isNotEmpty) return;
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
    subscriptions.add(
      f.onRegistered.listen(
        (token) => register(token).catchError((Object _) {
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
    await f.register();
    final first = await f.getInitialMessage();
    if (first != null) handle(first, false);
  }

  void close() {
    for (final s in subscriptions) {
      s.cancel();
    }
    subscriptions.clear();
  }

  Future<void> revoke() async {
    close();
    if (current != null) {
      await db.from('device_tokens').delete().eq('token', current!);
      await FirebaseMessaging.instance.unregister();
      current = null;
    }
  }
}
