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

bool validConfig(String url, String key) =>
    RegExp(r'^https://[a-z0-9]{20}\.supabase\.co$').hasMatch(url) &&
    RegExp(r'^sb_publishable_[a-zA-Z0-9_-]{12,}$').hasMatch(key);

class Radar extends StatefulWidget {
  const Radar({super.key});
  @override
  State<Radar> createState() => _Radar();
}

class _Radar extends State<Radar> {
  final storage = const FlutterSecureStorage(
    mOptions: MacOsOptions(
      usesDataProtectionKeychain: false,
      accountName: "pk.jobradar.jobradar",
    ),
  );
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

  ThemeData design(Brightness b) => ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xff006b60),
      brightness: b,
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
    ),
    useMaterial3: true,
  );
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
                      const Icon(Icons.radar, size: 58),
                      const SizedBox(height: 24),
                      Text(
                        'JobRadar PK',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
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
            return Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => auth.signOut(scope: SignOutScope.local),
                  child: const Text('Access not verified · Sign out'),
                ),
              ),
            );
          }
          return Workspace(store, widget.theme, key: ValueKey(session.user.id));
        },
      );
    },
  );
}
