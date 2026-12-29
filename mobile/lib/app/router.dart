import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/links.dart';
import '../features/authentication/change_password_page.dart';
import '../features/insights/insights_page.dart';
import '../features/jobs/domain/job_query.dart';
import '../features/jobs/presentation/details_page.dart';
import '../features/jobs/presentation/jobs_page.dart';
import '../features/notifications/push.dart';
import '../features/notifications/reminders.dart';
import '../features/settings/settings_page.dart';
import '../features/sources/source_health_page.dart';
import 'services.dart';

/// The signed-in app: four tabs that keep their place, plus full-screen pages.
class Workspace extends StatefulWidget {
  final Services services;
  final ValueChanged<ThemeMode> theme;
  const Workspace(this.services, this.theme, {super.key});
  @override
  State<Workspace> createState() => _Workspace();
}

class _Workspace extends State<Workspace> {
  final messenger = GlobalKey<ScaffoldMessengerState>();
  late final services = widget.services;
  late final push = Push(services.client, onNotification);
  late final Reminders reminders = Reminders(
    services.jobs,
    services.alarms,
    // Tabs are switched to; a job opens on top.
    onOpen: (path) =>
        path.startsWith('/job/') ? router.push(path) : router.go(path),
  );
  late final AppLifecycleListener lifecycle;
  late final GoRouter router = GoRouter(
    initialLocation: '/jobs',
    overridePlatformDefaultLocation: true,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => TabFrame(shell),
        branches: [
          for (final (path, page) in [
            ('/jobs', JobsPage(services, JobList.all)),
            ('/saved', JobsPage(services, JobList.saved)),
            ('/applied', JobsPage(services, JobList.applied)),
            (
              '/settings',
              SettingsPage(services, push, reminders, widget.theme),
            ),
          ])
            StatefulShellBranch(
              routes: [GoRoute(path: path, builder: (_, _) => page)],
            ),
        ],
      ),
      GoRoute(
        path: '/job/:id',
        redirect: (_, s) =>
            jobPath(s.pathParameters['id']) == null ? '/jobs' : null,
        builder: (_, s) => DetailsPage(services.jobs, s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/sources',
        builder: (_, _) => SourceHealthPage(services.sources),
      ),
      GoRoute(path: '/insights', builder: (_, _) => InsightsPage(services)),
      GoRoute(
        path: '/password',
        builder: (_, _) => ChangePassword(services.account),
      ),
    ],
  );

  void onNotification(String path, bool foreground) {
    if (!mounted) return;
    if (!foreground) {
      router.push(path);
      return;
    }
    messenger.currentState?.showSnackBar(
      SnackBar(
        content: Text(
          path.isEmpty ? 'Notification registration failed' : 'New job match',
        ),
        action: path.isEmpty
            ? null
            : SnackBarAction(label: 'View', onPressed: () => router.push(path)),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    // One permission question at a time.
    reminders.start(after: restore());
    lifecycle = AppLifecycleListener(onResume: reminders.refresh);
    services.sources
        .approvedHosts()
        .then(approveHosts)
        // The built-in hosts keep working without this list.
        .catchError((Object _) {});
  }

  Future<void> restore() async {
    try {
      final saved = await services.account.preferences();
      if (!mounted) return;
      widget.theme(ThemeMode.values.byName(saved.theme));
      if (saved.notify) await push.enable();
    } catch (_) {
      messenger.currentState?.showSnackBar(
        const SnackBar(
          content: Text('Check preferences and notification permissions.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    push.close();
    reminders.close();
    lifecycle.dispose();
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaffoldMessenger(
    key: messenger,
    child: Router.withConfig(config: router),
  );
}

class TabFrame extends StatelessWidget {
  final StatefulNavigationShell shell;
  const TabFrame(this.shell, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: shell,
        ),
      ),
    ),
    bottomNavigationBar: TabBarText(
      selected: shell.currentIndex,
      // Tapping the open tab again returns it to its first page.
      onSelect: (i) =>
          shell.goBranch(i, initialLocation: i == shell.currentIndex),
    ),
  );
}

/// Bottom navigation in words only.
class TabBarText extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  const TabBarText({required this.selected, required this.onSelect, super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (final (i, name) in const [
                'Jobs',
                'Saved',
                'Applied',
                'Settings',
              ].indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selected,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Container(
                        height: 64,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: i == selected
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: i == selected
                                  ? colors.onSurface
                                  : colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
