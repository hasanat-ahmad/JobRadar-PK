import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const authCallback = 'pk.jobradar.jobradar://auth/callback';

String? callbackCode(Uri uri) {
  if (uri.scheme != 'pk.jobradar.jobradar' ||
      uri.authority != 'auth' ||
      uri.path != '/callback' ||
      uri.hasFragment) {
    return null;
  }
  final codes = uri.queryParametersAll['code'];
  if (codes == null ||
      codes.length != 1 ||
      !RegExp(r'^[a-zA-Z0-9_-]{16,512}$').hasMatch(codes.single)) {
    return null;
  }
  return codes.single;
}

class AuthLinks {
  final SupabaseClient client;
  final void Function() failed;
  StreamSubscription<Uri>? listener;
  String? previous;
  AuthLinks(this.client, this.failed);
  void listen() {
    listener = AppLinks().uriLinkStream.listen((uri) async {
      final code = callbackCode(uri);
      if (code == null ||
          code == previous ||
          client.auth.currentSession != null) {
        return;
      }
      previous = code;
      try {
        await client.auth.exchangeCodeForSession(code);
      } catch (_) {
        failed();
      }
    }, onError: (_) => failed());
  }

  void close() {
    listener?.cancel();
  }
}

class PendingAccess extends StatelessWidget {
  final String account;
  final bool unavailable;
  final VoidCallback refresh, logout;
  const PendingAccess(
    this.account,
    this.unavailable,
    this.refresh,
    this.logout, {
    super.key,
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                unavailable ? 'Check your connection' : 'Awaiting approval',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              const SizedBox(height: 14),
              Text(
                unavailable ? 'We could not check your access. Try again.' : 'Share this account ID privately with the owner. Once approved, check access again.',
              ),
              if (!unavailable)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  child: SelectableText(account),
                ),
              FilledButton(
                onPressed: refresh,
                child: const Text('Check access'),
              ),
              TextButton(onPressed: logout, child: const Text('Sign out')),
            ],
          ),
        ),
      ),
    ),
  );
}
