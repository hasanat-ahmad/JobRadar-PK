import '../../app/theme.dart';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:material_ui/material_ui.dart';

class Vault extends LocalStorage {
  final storage = const FlutterSecureStorage();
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
    setState(() {
      busy = true;
      error = '';
    });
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

  bool visible = false;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = theme.textTheme.labelLarge?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
    );
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, size) => SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: size.maxWidth < 380 ? 20 : 26,
              vertical: 20,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 388),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Brand(),
                    SizedBox(
                      height: (size.maxHeight * .185).clamp(28.0, 168.0),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Welcome back',
                              style: theme.textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Sign in to your private job feed.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontSize: 17,
                              ),
                            ),
                            const SizedBox(height: 38),
                            Text('Email', style: label),
                            const SizedBox(height: 8),
                            Semantics(
                              label: 'Email',
                              child: TextField(
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.username],
                                autocorrect: false,
                                onChanged: (v) => email = v,
                                decoration: const InputDecoration(
                                  hintText: 'you@example.com',
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            Text('Password', style: label),
                            const SizedBox(height: 8),
                            Semantics(
                              label: 'Password',
                              child: TextField(
                                obscureText: !visible,
                                enableSuggestions: false,
                                autocorrect: false,
                                autofillHints: const [AutofillHints.password],
                                onChanged: (v) => password = v,
                                onSubmitted: busy ? null : (_) => submit(),
                                decoration: InputDecoration(
                                  hintText: 'Enter password',
                                  suffixIcon: IconButton(
                                    tooltip: visible
                                        ? 'Hide password'
                                        : 'Show password',
                                    onPressed: () =>
                                        setState(() => visible = !visible),
                                    icon: Icon(
                                      visible
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 21,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (error.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    error,
                                    style: TextStyle(
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 30),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(64, 54),
                                textStyle: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: busy ? null : submit,
                              child: Text(busy ? 'Signing in…' : 'Sign in'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
