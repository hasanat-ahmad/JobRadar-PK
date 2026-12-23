import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/router.dart';
import '../../app/services.dart';
import 'auth_links.dart';
import 'change_password_page.dart';
import 'login_page.dart';

/// Shows sign-in, password recovery or the app, depending on the session.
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
  late final services = Services.supabase(widget.client);
  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
    stream: stream,
    builder: (context, s) {
      final session = auth.currentSession;
      if (s.hasError || session == null || session.isExpired) {
        return Login(widget.client);
      }
      if (s.data?.event == AuthChangeEvent.passwordRecovery) {
        return ChangePassword(services.account, recovery: true);
      }
      return Workspace(services, widget.theme, key: ValueKey(session.user.id));
    },
  );
}
