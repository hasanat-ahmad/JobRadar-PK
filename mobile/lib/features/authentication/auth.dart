import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:material_ui/material_ui.dart';

class Vault extends LocalStorage {
  final storage = const FlutterSecureStorage(
    mOptions: MacOsOptions(
      usesDataProtectionKeychain: false,
      accountName: "pk.jobradar.jobradar",
    ),
  );
  @override
  Future<void> initialize() async {}
  @override
  Future<bool> hasAccessToken() => storage.containsKey(key: 'session');
  @override
  Future<String?> accessToken() => storage.read(key: 'session');
  @override
  Future<void> persistSession(String persistSessionString) =>
      storage.write(key: 'session', value: persistSessionString);
  @override
  Future<void> removePersistedSession() => storage.delete(key: 'session');
}

class Login extends StatefulWidget {
  final SupabaseClient client;
  const Login(this.client, {super.key});
  @override
  State<Login> createState() => _Login();
}

class _Login extends State<Login> {
  String email = '', password = '', error = '';
  bool busy = false;
  Future<void> submit() async {
    setState(() => busy = true);
    try {
      await widget.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (_) {
      error = 'Sign-in failed. Check your connection and credentials.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.radar, size: 56),
              const SizedBox(height: 24),
              Text(
                'JobRadar PK',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const Text('Sign in to your private job feed.'),
              const SizedBox(height: 28),
              TextField(
                keyboardType: TextInputType.emailAddress,
                onChanged: (v) => email = v,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 16),
              TextField(
                obscureText: true,
                enableSuggestions: false,
                autocorrect: false,
                onChanged: (v) => password = v,
                onSubmitted: busy ? null : (_) => submit(),
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              if (error.isNotEmpty) Text(error),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: busy ? null : submit,
                child: Text(busy ? 'Signing in…' : 'Sign in'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
