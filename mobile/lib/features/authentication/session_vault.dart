import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the session in the platform keychain instead of plain preferences.
class SessionVault extends LocalStorage {
  final storage = const FlutterSecureStorage();
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() => storage.containsKey(key: 'session');
  @override
  Future<String?> accessToken() => storage.read(key: 'session');
  @override
  Future<void> persistSession(String persistSessionString) =>
      storage.write(key: 'session', value: persistSessionString);
  @override
  Future<void> removePersistedSession() => storage.delete(key: 'session');
}
