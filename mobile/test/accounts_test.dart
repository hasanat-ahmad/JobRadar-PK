import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jobradar/features/settings/accounts.dart';
import 'package:jobradar/features/settings/settings.dart';
import 'package:jobradar/features/notifications/push.dart';

import 'widget_test.dart' show Repository, Client;

void main() {
  for (final isOwner in [false, true]) {
    testWidgets('Only owner sees requests (owner=$isOwner)', (t) async {
      final db = Repository();
      when(db.preferences).thenAnswer((_) async => {});
      when(db.isOwner).thenAnswer((_) async => isOwner);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Settings(db, Push(Client(), (_, _) {}), (_) {})),
        ),
      );
      await t.pumpAndSettle();
      expect(
        find.text('Access requests'),
        isOwner ? findsOneWidget : findsNothing,
      );
      expect(find.text('Change password'), findsOneWidget);
      verifyNever(db.pendingAccounts);
    });
  }
  testWidgets('review requires explicit confirmation, then reloads requests', (
    t,
  ) async {
    final db = Repository();
    const email = 'candidate@example.org';
    bool granted = false;
    when(db.pendingAccounts).thenAnswer(
      (_) async => [
        if (!granted) {'account_id': 'test-id', 'verified_email': email},
      ],
    );
    when(() => db.approve('test-id', email))
        .thenAnswer((_) async => granted = true);
    await t.pumpWidget(MaterialApp(home: Approvals(db)));
    await t.pumpAndSettle();
    for (final action in ['Cancel', 'Grant access']) {
      await t.tap(find.text('Review request'));
      await t.pumpAndSettle();
      expect(granted, isFalse);
      await t.tap(find.text(action));
      await t.pumpAndSettle();
    }
    expect(granted, isTrue);
    expect(find.textContaining('No verified accounts'), findsOneWidget);
    verify(() => db.approve('test-id', email)).called(1);
  });
  testWidgets('change requires current and matching different password', (
    t,
  ) async {
    final db = Repository();
    when(() => db.changePassword(any(), any())).thenAnswer((_) async {});
    await t.pumpWidget(MaterialApp(home: ChangePassword(db)));
    final fields = find.byType(TextField);
    for (final field in t.widgetList<TextField>(fields)) {
      expect(field.obscureText, isTrue);
    }
    for (final (old, next, repeat) in [
      ('', 'next example', 'next example'),
      ('next example', 'next example', 'next example'),
      ('old sample', 'next example', 'different'),
      ('old sample', 'short', 'short'),
    ]) {
      await t.enterText(fields.at(0), old);
      await t.enterText(fields.at(1), next);
      await t.enterText(fields.at(2), repeat);
      await t.tap(find.text('Update password'));
      await t.pumpAndSettle();
      verifyNever(() => db.changePassword(any(), any()));
    }
    await t.enterText(fields.at(1), 'next example');
    await t.enterText(fields.at(2), 'next example');
    await t.tap(find.text('Update password'));
    await t.pumpAndSettle();
    verify(() => db.changePassword('old sample', 'next example')).called(1);
  });
}
