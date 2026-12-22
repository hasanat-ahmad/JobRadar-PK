import 'features/authentication/access.dart';
import 'core/config.dart';
export 'core/config.dart' show validConfig;
import 'app/theme.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'features/authentication/auth.dart';
import 'features/jobs/data/store.dart';
import 'app/router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Radar());
}

class Radar extends StatefulWidget {
  const Radar({super.key});
  @override
  State<Radar> createState() => _Radar();
}

class _Radar extends State<Radar> {
  final storage = const FlutterSecureStorage();
  SupabaseClient? client;
  String url = '', key = '', error = '';
  bool busy = true;
  ThemeMode theme = ThemeMode.system;
  @override
  void initState() {
    super.initState();
    connect(true);
  }

  Future<void> connect(bool initial) async {
    setState(() => busy = true);
    try {
      if (initial) {
        url =
            await storage.read(key: 'endpoint') ??
            const String.fromEnvironment('SUPABASE_URL');
        key =
            await storage.read(key: 'public') ??
            const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
      }
      if (!validConfig(url, key)) {
        if (!initial) error = 'Use a hosted project and sb_publishable_ key.';
        return;
      }
      final s = await Supabase.initialize(
        url: url,
        publishableKey: key,
        debug: false,
        authOptions: FlutterAuthClientOptions(
          localStorage: Vault(),
          authFlowType: AuthFlowType.pkce,
          detectSessionInUri: false,
        ),
      );
      client = s.client;
      await storage.write(key: 'endpoint', value: url);
      await storage.write(key: 'public', value: key);
    } catch (_) {
      error = 'Could not initialize secure access.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: design(Brightness.light),
    darkTheme: design(Brightness.dark),
    themeMode: theme,
    home: busy
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : client == null
        ? Scaffold(
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Brand(),
                      const SizedBox(height: 24),
                      const Text(
                        'Connect your own Supabase project. Only use values from your dashboard.',
                      ),
                      const SizedBox(height: 20),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Project URL',
                        ),
                        onChanged: (v) => url = v.trim(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        decoration: const InputDecoration(
                          labelText: 'Publishable key',
                        ),
                        onChanged: (v) => key = v.trim(),
                      ),
                      Text(error),
                      FilledButton(
                        onPressed: () => connect(false),
                        child: const Text('Connect'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        : Gate(client!, (t) {
            if (mounted) setState(() => theme = t);
          }),
  );
}

class Gate extends StatefulWidget {
  final SupabaseClient client;
  final ValueChanged<ThemeMode> theme;
  const Gate(this.client, this.theme, {super.key});
  @override
  State<Gate> createState() => _Gate();
}

class _Gate extends State<Gate> {
  late final AuthLinks links;
  @override
  void initState() {
    super.initState();
    links = AuthLinks(widget.client, () {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sign-in link expired or invalid. Please try again.'),
          ),
        );
      }
    })..listen();
  }

  @override
  void dispose() {
    links.close();
    super.dispose();
  }

  late final auth = widget.client.auth;
  late final stream = auth.onAuthStateChange;
  late final store = Store(widget.client);
  late Future<bool> allowed;
  String? token;
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: stream,
    builder: (context, s) {
      final session = auth.currentSession;
      if (s.hasError || session == null || session.isExpired) {
        token = null;
        return Login(widget.client);
      }
      if (session.accessToken != token) {
        token = session.accessToken;
        allowed = widget.client.rpc<bool>('authorized');
      }
      return FutureBuilder<bool>(
        future: allowed,
        builder: (context, r) {
          if (r.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (r.data != true) {
            return PendingAccess(
              session.user.id,
              r.hasError,
              () => setState(
                () => allowed = widget.client.rpc<bool>('authorized'),
              ),
              () => auth.signOut(scope: SignOutScope.local),
            );
          }
          return Workspace(store, widget.theme, key: ValueKey(session.user.id));
        },
      );
    },
  );
}
