import 'dart:async';

import 'package:app_links/app_links.dart';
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
