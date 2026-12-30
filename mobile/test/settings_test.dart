import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jobradar/app/services.dart';
import 'package:jobradar/app/theme.dart';
import 'package:jobradar/features/authentication/change_password_page.dart';
import 'package:jobradar/features/notifications/alarms.dart';
import 'package:jobradar/features/notifications/push.dart';
import 'package:jobradar/features/notifications/reminders.dart';
import 'package:jobradar/features/settings/preferences.dart';
import 'package:jobradar/features/settings/settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'support.dart';

Reminders reminders(Services s) => Reminders(s.jobs, s.alarms, onOpen: (_) {});

void main() {
  setUpAll(() => registerFallbackValue(const Preferences()));
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('closing reminders can be switched off', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 2400);
    addTearDown(t.view.reset);
    final alarms = FakeAlarms();
    final services = fakeServices(FakeJobs([]), alarms: alarms);
    when(() => services.account.savePreferences(any()))
        .thenAnswer((_) async {});
    await alarms.set(
      Reminder(path: '/saved', title: '', body: '', when: DateTime(2099)),
    );
    final shared = reminders(services);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsPage(
            services,
            Push(Client(), (_, _) {}),
            shared,
            (_) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Remind me before jobs close'));
    await t.tap(find.text('Remind me to follow up'));
    await t.tap(find.text('Save preferences'));
    await t.pumpAndSettle();
    expect(alarms.scheduled, isEmpty);
    expect((await shared.choices()).closing, isFalse);

    await t.pumpAndSettle(const Duration(seconds: 5)); // Message closes.
    alarms.permitted = false;
    await t.tap(find.text('Remind me before jobs close'));
    await t.tap(find.text('Save preferences'));
    await t.pumpAndSettle();
    expect(alarms.asked, 1);
    expect(find.textContaining('allow notifications'), findsOneWidget);
  });

  testWidgets('choices are saved together and apply the theme', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 2400);
    addTearDown(t.view.reset);
    final services = fakeServices(
      FakeJobs([]),
      preferences: const Preferences(
        rules: {
          AlertRule.employment: ['Temporary'],
        },
      ),
    );
    when(() => services.account.savePreferences(any()))
        .thenAnswer((_) async {});
    ThemeMode? theme;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsPage(
            services,
            Push(Client(), (_, _) {}),
            reminders(services),
            (v) => theme = v,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Access requests'), findsNothing);
    expect(find.text('Temporary'), findsOneWidget);
    await t.tap(find.text('Dark'));
    await t.tap(find.text('Junior'));
    await t.tap(find.text('Contract'));
    await t.enterText(find.byType(TextFormField), 'Lahore, , Karachi ');
    await t.tap(find.text('Save preferences'));
    await t.pumpAndSettle();
    final saved =
        verify(() => services.account.savePreferences(captureAny()))
                .captured
                .single
            as Preferences;
    expect(theme, ThemeMode.dark);
    expect(saved.toRow(), {
      'theme': 'dark',
      'notification_enabled': false,
      'notification_frequency': 'SYNC',
      'preferred_categories': <String>[],
      'preferred_experience_levels': ['Junior'],
      'preferred_work_modes': <String>[],
      'preferred_employment_types': ['Temporary', 'Contractor', 'Contract'],
      'preferred_locations': ['Lahore', 'Karachi'],
    });
  });

  testWidgets('shows how many jobs the alert choices match', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(400, 2400);
    addTearDown(t.view.reset);
    final services = fakeServices(
      FakeJobs([sampleJob(1), sampleJob(2, experience: 'Senior')]),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsPage(
            services,
            Push(Client(), (_, _) {}),
            reminders(services),
            (_) {},
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('2 of 2 current jobs'), findsOneWidget);
    await t.tap(find.text('Junior'));
    await t.pump();
    expect(find.textContaining('1 of 2 current jobs'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Islamabad');
    await t.pump();
    expect(find.textContaining('0 of 2 current jobs'), findsOneWidget);
    expect(find.textContaining('rather than a city'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'pakistan');
    await t.pump();
    expect(find.textContaining('1 of 2 current jobs'), findsOneWidget);
  });

  test('a job in both fields alerts for either', () {
    const prefs = Preferences(
      rules: {
        AlertRule.categories: ['AI_ML'],
      },
    );
    expect(prefs.wouldAlert(sampleJob(1, category: 'BOTH')), isTrue);
    expect(prefs.wouldAlert(sampleJob(1, category: 'AI_ML')), isTrue);
    expect(
      prefs.wouldAlert(sampleJob(1, category: 'MOBILE_DEVELOPMENT')),
      isFalse,
    );
  });

  for (final brightness in Brightness.values) {
    testWidgets('selected choices stay readable in ${brightness.name}', (
      t,
    ) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(400, 2400);
      addTearDown(t.view.reset);
      final services = fakeServices(
        FakeJobs([]),
        preferences: const Preferences(
          rules: {
            AlertRule.employment: ['Temporary'],
          },
        ),
      );
      await t.pumpWidget(
        MaterialApp(
          theme: design(brightness),
          home: Scaffold(
            body: SettingsPage(
              services,
              Push(Client(), (_, _) {}),
              reminders(services),
              (_) {},
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final background = Theme.of(t.element(find.byType(SettingsPage)))
          .chipTheme
          .selectedColor;
      // One multiple-choice chip and one single-choice chip.
      for (final label in ['Temporary', 'Same as phone']) {
        final text = t.renderObject<RenderParagraph>(find.text(label));
        expect(text.text.style?.color, isNot(background), reason: label);
      }
    });
  }

  test('a choice switches off every spelling it covers', () {
    final prefs = Preferences.fromRow({
      'preferred_employment_types': ['Contract'],
    }).toggle(AlertRule.employment, ['Contractor', 'Contract']);
    expect(prefs.rules[AlertRule.employment], isEmpty);
  });

  testWidgets('change requires current and matching different password', (
    t,
  ) async {
    final account = Account();
    when(() => account.changePassword(any(), any())).thenAnswer((_) async {});
    await t.pumpWidget(MaterialApp(home: ChangePassword(account)));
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
      verifyNever(() => account.changePassword(any(), any()));
    }
    await t.enterText(fields.at(1), 'next example');
    await t.enterText(fields.at(2), 'next example');
    await t.tap(find.text('Update password'));
    await t.pumpAndSettle();
    verify(() => account.changePassword('old sample', 'next example'))
        .called(1);
  });
}
