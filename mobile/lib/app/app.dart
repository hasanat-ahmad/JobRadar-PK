import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/config.dart';
import '../features/authentication/gate.dart';
import '../features/authentication/session_vault.dart';
import 'connect_page.dart';
import 'theme.dart';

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
          localStorage: SessionVault(),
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
        ? ConnectPage(
            url: url,
            publicKey: key,
            error: error,
            connect: (u, k) {
              url = u;
              key = k;
              connect(false);
            },
          )
        : Gate(client!, (t) {
            if (mounted) setState(() => theme = t);
          }),
  );
}
