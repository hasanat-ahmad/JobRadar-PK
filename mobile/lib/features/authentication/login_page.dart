import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/theme.dart';
import 'auth_links.dart';
import 'google_provider.dart';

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

  Future<void> google() async {
    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      if (!await googleAvailable()) {
        error = 'Google sign-in is temporarily unavailable. Use email instead.';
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

  Future<void> requestReset() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
    if (!email.trim().contains('@')) {
      setState(() {
        notice = '';
        error = 'Enter your email above to request a reset link.';
      });
      return;
    }
    setState(() {
      busy = true;
      error = '';
      notice = '';
    });
    try {
      await widget.client.auth.resetPasswordForEmail(
        email.trim(),
        redirectTo: authCallback,
      );
      notice =
          'If your email is registered, open the reset link on this phone.';
    } catch (_) {
      error =
          'Could not send a reset link. Check the address or try again later.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> submit() async {
    if (busy) return;
    FocusScope.of(context).unfocus();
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
          notice = 'Check your email to finish signing up.';
        }
        return;
      }
      await widget.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
    } on AuthException catch (e) {
      error = switch (e.code) {
        'user_already_exists' ||
        'email_exists' => 'This email is already registered. Sign in instead.',
        'weak_password' =>
          'Use a stronger password with at least 12 characters.',
        'over_request_rate_limit' ||
        'over_email_send_rate_limit' => 'Too many requests. Try again later.',
        'email_not_confirmed' => 'Confirm your email before signing in.',
        _ =>
          signup
              ? 'Could not create an account. Check your email and password.'
              : 'Check your email and password and try again.',
      };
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
                                  ? 'Sign up with email or Google.'
                                  : 'Sign in to see your jobs.',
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
                                onPressed: busy ? null : requestReset,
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
