import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:jobradar/main.dart';
import 'package:jobradar/features/applications/details.dart';
import 'package:jobradar/features/jobs/domain/jobs.dart';
import 'package:jobradar/features/jobs/presentation/feed.dart';
import 'package:jobradar/features/jobs/data/store.dart';
import 'package:jobradar/features/authentication/auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:jobradar/app/router.dart';

class Repository extends Mock implements Store {}

class Client extends Mock implements SupabaseClient {}

void main() {
  const q = Search(1);
  setUpAll(() => registerFallbackValue(q));
  test('Supabase endpoints and keys', () {
    expect(
      validConfig(
        'https://abcdefghijklmnopqrst.supabase.co',
        'sb_publishable_abcdefghijklm',
      ),
      isTrue,
    );
    expect(validConfig('https://localhost', 'service_role'), isFalse);
  });
  test('links', () {
    expect(jobPath('bad'), isNull);
    expect(safeLink('https://himalayas.app/jobs/1'), isNotNull);
    for (final v in [
      'javascript:alert(1)',
      'https://himalayas.app@evil.com',
      'http://himalayas.app',
      'https://himalayas.app.evil.com/',
    ]) {
      expect(safeLink(v), isNull);
    }
  });
  blocTest<Feed, FeedState>(
    'paginates',
    build: () {
      final repo = Repository();
      when(() => repo.page(q, 0))
          .thenAnswer((_) async => List.generate(20, (i) => {'id': i}));
      when(() => repo.page(q, 20)).thenAnswer(
        (_) async => [
          {'id': 20},
        ],
      );
      return Feed(repo, q);
    },
    act: (f) async {
      await f.load();
      await f.load(append: true);
    },
    verify: (f) {
      expect(f.state.rows.length, 21);
      expect(f.state.more, false);
    },
  );
  testWidgets('sign in and signup', (t) async {
    await t.pumpWidget(MaterialApp(home: Login(Client())));
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Sign up'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    await t.ensureVisible(find.text('Sign up'));
    await t.tap(find.text('Sign up'));
    await t.pumpAndSettle();
    expect(find.text('Create account'), findsNWidgets(2));
  });
  testWidgets('navigation, search and save', (t) async {
    final repo = Repository();
    const id = '00000000-0000-4000-8000-000000000001';
    when(() => repo.client).thenReturn(Client());
    when(repo.preferences).thenAnswer((_) async => {});
    when(repo.overview).thenAnswer((_) async => {});
    when(() => repo.page(any(), 0)).thenAnswer(
      (_) async => [
        {
          'id': id,
          'title': 'Flutter',
          'company': 'Fixture',
          'attribution': 'Test',
          'saved': false,
          'status': 'ACTIVE',
        },
      ],
    );
    when(() => repo.bookmark(id, true)).thenAnswer((_) async {});
    await t.pumpWidget(MaterialApp(home: Workspace(repo, (_) {})));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.search).first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Flutter');
    await t.tap(find.byTooltip('Search'));
    await t.pumpAndSettle();
    expect(
      (verify(() => repo.page(captureAny(), 0)).captured.last as Search).text,
      'Flutter',
    );
    await t.tap(find.byTooltip('Bookmark'));
    await t.pumpAndSettle();
    verify(() => repo.bookmark(id, true)).called(1);
  });

  testWidgets('tracks private notes with existing applied time', (t) async {
    final store = Repository();
    when(() => store.details('id')).thenAnswer(
      (_) async => {
        'company': 'Fixture',
        'title': 'ML Engineer',
        'attribution': 'Source',
        'saved': false,
        'application_status': 'APPLIED',
        'applied_at': '2026-01-01T00:00:00Z',
      },
    );
    when(
      () => store.track('id', 'APPLIED', 'Follow up', '2026-01-01T00:00:00Z'),
    ).thenAnswer((_) async {});
    await t.pumpWidget(MaterialApp(home: Details(store, 'id')));
    await t.pumpAndSettle();
    await t.tap(find.text('Track application'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Follow up');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    verify(
      () => store.track('id', 'APPLIED', 'Follow up', '2026-01-01T00:00:00Z'),
    ).called(1);
  });
  test('filter change discards previous results', () async {
    final store = Repository();
    const filter = Search(2, fields: {'status': 'EXPIRED'});
    when(() => store.page(filter, 0)).thenAnswer((_) async => []);
    final feed = Feed(store, q);
    await feed.load(next: filter);
    expect(feed.state.failure, isNull);
    expect(feed.search.fields['status'], 'EXPIRED');
    verify(() => store.page(filter, 0)).called(1);
    await feed.close();
  });
}
