import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:jobradar/features/authentication/login_page.dart';
import 'package:jobradar/features/authentication/auth_links.dart';
import 'package:jobradar/features/authentication/change_password_page.dart';

import 'support.dart';

void main() {
  testWidgets('any email can submit signup without an owner step', (t) async {
    final client = Client();
    final auth = Auth();
    when(() => client.auth).thenReturn(auth);
    when(
      () => auth.signUp(
        email: 'reader@example.org',
        password: 'example long passphrase',
        emailRedirectTo: authCallback,
      ),
    ).thenAnswer((_) async => AuthResponse());
    await t.pumpWidget(MaterialApp(home: Login(client)));
    await t.ensureVisible(find.text('Sign up'));
    await t.tap(find.text('Sign up'));
    await t.pumpAndSettle();
    expect(find.text('Continue with Google'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'reader@example.org');
    await t.enterText(find.byType(TextField).last, 'example long passphrase');
    await t.ensureVisible(find.byType(FilledButton));
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(find.textContaining('Check your email'), findsOneWidget);
    expect(find.textContaining('approval'), findsNothing);
    verify(
      () => auth.signUp(
        email: 'reader@example.org',
        password: 'example long passphrase',
        emailRedirectTo: authCallback,
      ),
    ).called(1);
  });
  testWidgets('password visibility is opt-in and reversible', (t) async {
    await t.pumpWidget(MaterialApp(home: Login(Client())));
    bool hidden() =>
        t.widget<TextField>(find.byType(TextField).last).obscureText;
    expect(hidden(), isTrue);
    await t.tap(find.byTooltip('Show password'));
    await t.pump();
    expect(hidden(), isFalse);
    await t.tap(find.byTooltip('Hide password'));
    await t.pump();
    expect(hidden(), isTrue);
  });
  testWidgets('users request their own password reset link', (t) async {
    final client = Client();
    final auth = Auth();
    when(() => client.auth).thenReturn(auth);
    when(
      () => auth.resetPasswordForEmail(
        'reader@example.org',
        redirectTo: authCallback,
      ),
    ).thenAnswer((_) async {});
    await t.pumpWidget(MaterialApp(home: Login(client)));
    await t.enterText(find.byType(TextField).first, 'reader@example.org');
    await t.ensureVisible(find.text('Forgot password?'));
    await t.tap(find.text('Forgot password?'));
    await t.pumpAndSettle();
    expect(find.textContaining('open the reset link'), findsOneWidget);
    verify(
      () => auth.resetPasswordForEmail(
        'reader@example.org',
        redirectTo: authCallback,
      ),
    ).called(1);
  });
  testWidgets('a recovery session prompts only for a matching new password', (
    t,
  ) async {
    final account = Account();
    when(() => account.finishReset(any())).thenAnswer((_) async {});
    await t.pumpWidget(
      MaterialApp(home: ChangePassword(account, recovery: true)),
    );
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));
    await t.enterText(fields.first, 'new test password');
    await t.enterText(fields.last, 'wrong');
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    verifyNever(() => account.finishReset(any()));
    await t.enterText(fields.last, 'new test password');
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    verify(() => account.finishReset('new test password')).called(1);
  });
}
