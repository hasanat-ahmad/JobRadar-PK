import 'package:supabase_flutter/supabase_flutter.dart';

import 'preferences.dart';

class AccountRepository {
  final SupabaseClient client;
  const AccountRepository(this.client);

  Future<Preferences> preferences() async => Preferences.fromRow(
    await client.from('user_preferences').select().maybeSingle() ?? {},
  );

  Future<void> savePreferences(Preferences value) => client
      .from('user_preferences')
      .upsert({...value.toRow(), 'user_id': client.auth.currentUser!.id});

  Future<void> finishReset(String next) =>
      client.auth.updateUser(UserAttributes(password: next));

  Future<void> changePassword(String current, String next) => client.auth
      .updateUser(UserAttributes(currentPassword: current, password: next));

  Future<void> signOut() => client.auth.signOut();

  /// Permanently removes the account and everything private to it.
  Future<void> delete() async {
    await client.rpc('delete_self');
    await signOut();
  }
}
