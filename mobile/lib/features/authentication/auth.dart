import 'dart:convert';
import 'dart:io';

import '../../core/config.dart';
import 'access.dart';
import 'recovery.dart';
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
  bool busy = false, signup = false;
  String notice = '';
  Future<bool> googleAvailable() async {
    const storage = FlutterSecureStorage();
    final url = await storage.read(key: 'endpoint') ?? '';
    final key = await storage.read(key: 'public') ?? '';
    if (!validConfig(url, key)) return false;
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = await http.getUrl(Uri.parse('$url/auth/v1/settings'));
      req.followRedirects = false;
      req.headers.set('apikey', key);
      final response = await req.close().timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) {
        throw const HttpException('Provider status unavailable');
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 10));
      return jsonDecode(body)['external']['google'] == true;
    } finally {
      http.close(force: true);
    }
  }

  Future<void> google() async {
    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      if (!await googleAvailable()) {
        error =
            'Google sign-in is awaiting setup by the owner. Use email for now.';
        return;
      }
      if (!mounted) return;
      final opened = await widget.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: authCallback,
      );
      if (!opened) throw StateError('Browser unavailable');
    } catch (_) {
      error = 'Google sign-in is unavailable. Try email instead.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      if (signup) {
        if (!email.trim().contains('@') || password.length < 12) {
          error = 'Enter an email and a password of at least 12 characters.';
          return;
        }
        final result = await widget.client.auth.signUp(
          email: email.trim(),
          password: password,
          emailRedirectTo: authCallback,
        );
        if (result.session == null) {
          signup = false;
          visible = false;
          notice = 'Check your email for a confirmation link. Feed access requires owner approval.';
        }
        return;
      }
      await widget.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } catch (_) {
      error = signup
          ? 'Could not create an account. Check the email address or try later.'
          : 'Sign-in failed. Check your connection and credentials.';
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
                    SizedBox(height: (size.maxHeight * .08).clamp(28.0, 168.0)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: AutofillGroup(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              signup ? 'Create account' : 'Welcome back',
                              style: theme.textTheme.headlineLarge,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              signup
                                  ? 'The owner reviews new accounts before granting access.'
                                  : 'Sign in to your private job feed.',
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
                                  hintText: 'Enter your email',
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
                                autofillHints: [
                                  signup
                                      ? AutofillHints.newPassword
                                      : AutofillHints.password,
                                ],
                                onChanged: (v) => password = v,
                                onSubmitted: busy ? null : (_) => submit(),
                                decoration: InputDecoration(
                                  hintText: signup
                                      ? 'At least 12 characters'
                                      : 'Enter password',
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
                            if (notice.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(notice),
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
                              child: Text(
                                busy
                                    ? 'Please wait…'
                                    : signup
                                    ? 'Create account'
                                    : 'Sign in',
                              ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(64, 52),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              onPressed: busy ? null : google,
                              child: const Text('Continue with Google'),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      signup = !signup;
                                      error = '';
                                      notice = '';
                                      visible = false;
                                    }),
                              child: Text(
                                signup
                                    ? 'Already registered? Sign in'
                                    : 'Sign up',
                              ),
                            ),
                            if (!signup)
                              TextButton(
                                onPressed: busy
                                    ? null
                                    : () async {
                                        final ok = await Navigator.push<bool>(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                Recovery(email.trim()),
                                          ),
                                        );
                                        if (context.mounted && ok == true) {
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                                const SnackBar(
                                                  content: Text(
                                                    'Password updated. Sign in with your new password.',
                                                  ),
                                                ),
                                              );
                                        }
                                      },
                                child: const Text('Forgot password?'),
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
