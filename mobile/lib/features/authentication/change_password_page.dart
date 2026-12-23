import 'package:material_ui/material_ui.dart';

import '../../core/widgets.dart';
import '../settings/account_repository.dart';

class ChangePassword extends StatefulWidget {
  final AccountRepository account;
  final bool recovery;
  const ChangePassword(this.account, {this.recovery = false, super.key});
  @override
  State<ChangePassword> createState() => _ChangePassword();
}

class _ChangePassword extends State<ChangePassword> {
  String current = '', next = '', repeat = '', error = '';
  bool saving = false;
  Future<void> save() async {
    if (saving) return;
    if ((!widget.recovery && current.isEmpty) ||
        next.length < 12 ||
        next != repeat ||
        next == current) {
      setState(
        () => error = widget.recovery
            ? 'Enter the same new password of at least 12 characters twice.'
            : 'Enter your current password and a different password of at least 12 characters twice.',
      );
      return;
    }
    setState(() {
      saving = true;
      error = '';
    });
    try {
      if (widget.recovery) {
        await widget.account.finishReset(next);
        return;
      }
      await widget.account.changePassword(current, next);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = widget.recovery
              ? 'Could not update. Request a new link and try again.'
              : 'Could not update. Check your current password and connection, then try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.recovery ? 'Reset password' : 'Change password'),
    ),
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.all(gutter(context)),
        children: [
          const Text(
            'Choose a password of at least 12 characters. Other devices may need to sign in again.',
          ),
          for (final label in [
            if (!widget.recovery) 'Current password',
            'New password',
            'Confirm password',
          ]) ...[
            const SizedBox(height: 18),
            TextField(
              enabled: !saving,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              autofillHints: [
                label == 'Current password'
                    ? AutofillHints.password
                    : AutofillHints.newPassword,
              ],
              decoration: InputDecoration(labelText: label),
              onChanged: (value) {
                if (label == 'Current password') {
                  current = value;
                } else if (label == 'New password') {
                  next = value;
                } else {
                  repeat = value;
                }
              },
            ),
          ],
          if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: saving ? null : save,
            child: Text(saving ? 'Updating…' : 'Update password'),
          ),
        ],
      ),
    ),
  );
}
