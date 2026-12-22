import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jobradar/features/authentication/access.dart';

void main() {
  test('only the exact app callback with one PKCE code is accepted', () {
    const code = 'abcdefghij0123456789';
    expect(callbackCode(Uri.parse('$authCallback?code=$code')), code);
    for (final bad in [
      'https://auth/callback?code=$code',
      'pk.jobradar.jobradar://other/callback?code=$code',
      '$authCallback/bad?code=$code',
      '$authCallback?code=$code&code=second',
      '$authCallback?code=$code#access_token=unsafe',
      '$authCallback?code=x',
    ]) {
      expect(callbackCode(Uri.parse(bad)), isNull);
    }
  });
  testWidgets('pending user can retry or sign out without viewing jobs', (
    t,
  ) async {
    var retried = false, loggedOut = false;
    await t.pumpWidget(
      MaterialApp(
        home: PendingAccess(
          'test account',
          false,
          () => retried = true,
          () => loggedOut = true,
        ),
      ),
    );
    expect(find.text('Awaiting approval'), findsOneWidget);
    expect(find.text('Jobs'), findsNothing);
    await t.tap(find.text('Check access'));
    await t.tap(find.text('Sign out'));
    expect(retried && loggedOut, isTrue);
  });
}
