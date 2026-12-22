import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:jobradar/app/theme.dart';
import 'package:jobradar/app/router.dart';
import 'package:jobradar/features/authentication/auth.dart';
import 'package:jobradar/features/jobs/domain/jobs.dart';

import 'widget_test.dart' show Repository, Client;

void main() {
  setUpAll(() => registerFallbackValue(const Search(0)));
  test('discovery ages use elapsed time across timezone offsets', () {
    final now = DateTime.utc(2026, 12, 22, 8);
    expect(elapsedLabel(null, now), '');
    expect(elapsedLabel('2026-12-22T12:59:55+05:00', now), 'now');
    expect(elapsedLabel('2026-12-22T12:45:00+05:00', now), '15m');
    expect(elapsedLabel('2026-12-22T00:00:00Z', now), '8h');
    expect(elapsedLabel('2026-12-20T00:00:00Z', now), '2d');
  });
  testWidgets('password visibility is opt-in and reversible', (t) async {
    await t.pumpWidget(
      MaterialApp(theme: design(Brightness.light), home: Login(Client())),
    );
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
  for (final width in [360.0, 440.0]) {
    testWidgets(
      'Inbox at $width keeps search with category and opens overview',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = Size(width, 860);
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final repo = Repository();
        when(() => repo.client).thenReturn(Client());
        when(repo.preferences).thenAnswer((_) async => {});
        when(repo.overview).thenAnswer(
          (_) async => {
            'active': 27,
            'mobile': 10,
            'ai': 17,
            'today': 4,
            'attention': 0,
            'monitored': 4,
            'sync': DateTime.now().toIso8601String(),
          },
        );
        final requests = <Search>[];
        when(() => repo.page(any(), 0)).thenAnswer((call) async {
          requests.add(call.positionalArguments.first as Search);
          return [
            {
              'title': 'Senior Machine Learning Engineer, Applied Research',
              'company': 'Example',
              'saved': false,
              'work_mode': 'Remote',
              'attribution': 'Himalayas ML',
              'status': 'ACTIVE',
              'discovered_at': '2026-01-01T00:00:00Z',
            },
          ];
        });
        await t.pumpWidget(
          MaterialApp(
            theme: design(width < 400 ? Brightness.dark : Brightness.light),
            home: Workspace(repo, (_) {}),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Himalayas ML'), findsOneWidget);
        await t.enterText(find.byType(TextField), 'Flutter');
        await t.tap(find.text('Mobile 10'));
        await t.pumpAndSettle();
        expect(requests.last.text, 'Flutter');
        expect(requests.last.fields['category'], 'MOBILE_DEVELOPMENT');
        await t.tap(find.text('AI/ML 17'));
        await t.pumpAndSettle();
        expect(requests.last.fields['category'], 'AI_ML');
        await t.tap(find.text('All 27'));
        await t.pumpAndSettle();
        expect(requests.last.fields, isEmpty);
        expect(requests.last.text, 'Flutter');
        await t.tap(find.text('Clear search and filters'));
        await t.pumpAndSettle();
        expect(requests.last.text, isEmpty);
        await t.tap(find.text('Synced now'));
        await t.pumpAndSettle();
        expect(find.text('Found today'), findsOneWidget);
        expect(find.text('Source health'), findsOneWidget);
        verify(repo.overview).called(1);
      },
    );
  }
}
