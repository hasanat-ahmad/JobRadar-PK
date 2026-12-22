import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../features/jobs/data/store.dart';
import '../features/jobs/domain/jobs.dart';
import '../features/jobs/presentation/list.dart';
import '../features/applications/details.dart';
import '../features/dashboard/home.dart';
import '../features/settings/settings.dart';
import '../features/notifications/push.dart';

const names = ['Home', 'Discover', 'Saved', 'Applications', 'Settings'];
const icons = [
  Icons.home_outlined,
  Icons.search,
  Icons.bookmark_outline,
  Icons.work_outline,
  Icons.tune,
];

class Workspace extends StatefulWidget {
  final Store store;
  final ValueChanged<ThemeMode> theme;
  const Workspace(this.store, this.theme, {super.key});
  @override
  State<Workspace> createState() => _Workspace();
}

class _Workspace extends State<Workspace> {
  final messenger = GlobalKey<ScaffoldMessengerState>();
  late final Push push = Push(widget.store.client, (path, foreground) {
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
  });
  late final GoRouter router = GoRouter(
    initialLocation: '/0',
    overridePlatformDefaultLocation: true,
    routes: [
      GoRoute(path: '/sources', builder: (_, _) => Sources(widget.store)),
      GoRoute(
        path: '/job/:id',
        redirect: (_, s) =>
            jobPath(s.pathParameters['id']) == null ? '/0' : null,
        builder: (_, s) => Details(widget.store, s.pathParameters['id']!),
      ),
      for (int i = 0; i < 5; i++)
        GoRoute(
          path: '/$i',
          builder: (context, s) => Scaffold(
            appBar: i == 0 ? null : AppBar(title: Text(names[i])),
            body: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: i == 4
                      ? Settings(widget.store, push, widget.theme)
                      : Listings(widget.store, i, key: ValueKey(i)),
                ),
              ),
            ),
            bottomNavigationBar: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Theme.of(context).dividerColor),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: NavigationBar(
                  selectedIndex: i,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: (n) => context.go('/$n'),
                  destinations: [
                    for (int k = 0; k < 5; k++)
                      NavigationDestination(
                        icon: Icon(icons[k]),
                        label: names[k],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );
  @override
  void initState() {
    super.initState();
    restore();
  }

  Future<void> restore() async {
    try {
      final r = await widget.store.preferences();
      if (!mounted) return;
      widget.theme(ThemeMode.values.byName(r['theme'] ?? 'system'));
      if (r['notification_enabled'] == true) await push.enable();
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
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaffoldMessenger(
    key: messenger,
    child: Router.withConfig(config: router),
  );
}
