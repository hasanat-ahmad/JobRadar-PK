import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:jobradar/features/insights/analysis.dart';
import 'package:jobradar/features/insights/compare_skills_page.dart';

import 'package:jobradar/features/notifications/push.dart';

import 'support.dart';

void main() {
  const skills = ['AI', 'Dart', 'React Native', 'C++', 'Dart'];
  final job = sampleJob(1, title: 'Engineer', skills: skills);
  test('skills use word boundaries, case folding and literal punctuation', () {
    final result = SkillMatch(skills, 'email Dart react\nnative C++');
    expect(result.found, ['Dart', 'React Native', 'C++']);
    expect(result.missing, ['AI']);
    expect(result.percent, 75);
    expect(SkillMatch(const [], 'Flutter').percent, isNull);
  });
  test('insights count each job once and ignore missing data', () {
    final values = topValues([
      job,
      sampleJob(2),
      sampleJob(3, skills: ['Dart']),
    ], (j) => j.skills);
    expect(values.first.key, 'Dart');
    expect(values.first.value, 2);
    expect(values.length, 4);
  });
  testWidgets('comparison clears private input', (t) async {
    await t.pumpWidget(MaterialApp(home: CompareSkills(job)));
    await t.enterText(find.byType(TextField), 'private sample Dart');
    await t.pump();
    await t.tap(find.text('Compare on device'));
    await t.pumpAndSettle();
    expect(find.text('private sample Dart'), findsNothing);
    expect(find.text('25% skill overlap'), findsOneWidget);
  });
  test('closed push subscription rejects delayed token callbacks', () async {
    final push = Push(Client(), (_, _) {})..close();
    await expectLater(push.persist('a' * 30), throwsStateError);
    await push.revoke();
    expect(push.current, isNull);
  });
}
