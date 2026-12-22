import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jobradar/features/insights/analysis.dart';
import 'package:jobradar/features/insights/insights.dart';
import 'package:jobradar/features/authentication/recovery.dart';
import 'package:jobradar/features/notifications/push.dart';

import 'widget_test.dart' show Client;

void main() {
  const job = {
    'title': 'Engineer',
    'skills': ['AI', 'Dart', 'React Native', 'C++', 'Dart'],
  };
  test('skills use word boundaries, case folding and literal punctuation', () {
    final result = SkillMatch(job, 'email Dart react\nnative C++');
    expect(result.found, ['Dart', 'React Native', 'C++']);
    expect(result.missing, ['AI']);
    expect(result.percent, 75);
    expect(SkillMatch({}, 'Flutter').percent, isNull);
  });
  test('insights count each job once and ignore missing data', () {
    final values = topValues([
      job,
      {},
      {
        'skills': ['Dart'],
      },
    ], 'skills');
    expect(values.first.key, 'Dart');
    expect(values.first.value, 2);
    expect(values.length, 4);
  });
  testWidgets('comparison clears private input', (t) async {
    await t.pumpWidget(const MaterialApp(home: CompareSkills(job)));
    await t.enterText(find.byType(TextField), 'private sample Dart');
    await t.pump();
    await t.tap(find.text('Compare on device'));
    await t.pumpAndSettle();
    expect(find.text('private sample Dart'), findsNothing);
    expect(find.text('25% skill overlap'), findsOneWidget);
  });
  testWidgets('recovery rejects mismatched passwords before calling Auth', (
    t,
  ) async {
    var calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Recovery(
          'test@example.org',
          recover: (email, code, password) async {
            calls++;
          },
        ),
      ),
    );
    final fields = find.byType(TextField);
    await t.enterText(fields.at(1), '123456');
    await t.enterText(fields.at(2), 'sample test password');
    await t.enterText(fields.at(3), 'different');
    await t.ensureVisible(find.byType(FilledButton));
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(calls, 0);
    expect(find.textContaining('at least 12'), findsOneWidget);
    await t.enterText(fields.at(3), 'sample test password');
    await t.ensureVisible(find.byType(FilledButton));
    await t.tap(find.byType(FilledButton));
    await t.pumpAndSettle();
    expect(calls, 1);
  });
  test('closed push subscription rejects delayed token callbacks', () async {
    final push = Push(Client(), (_, _) {})..close();
    await expectLater(push.persist('a' * 30), throwsStateError);
    await push.revoke();
    expect(push.current, isNull);
  });
}
