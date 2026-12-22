import 'package:material_ui/material_ui.dart';

import '../../core/widgets.dart';
import '../jobs/data/store.dart';
import '../jobs/domain/jobs.dart';

class Approvals extends StatefulWidget {
  final Store store;
  const Approvals(this.store, {super.key});
  @override
  State<Approvals> createState() => _Approvals();
}

class _Approvals extends State<Approvals> {
  int revision = 0;
  bool busy = false;
  Future<void> approve(RowData account) async {
    if (busy) return;
    final email = account['verified_email'] as String;
    final id = account['account_id'] as String;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Grant feed access?'),
        content: Text(
          '$email\n$id\n\nConfirm the address and account ID with the applicant first. This grants access to jobs, never your notes or account controls.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Grant access'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => busy = true);
    await guard(context, () async {
      final added = await widget.store.approve(id, email);
      if (mounted) {
        message(
          context,
          added
              ? 'Access granted'
              : 'Account changed or already approved. Check the list again.',
        );
      }
    });
    if (mounted) {
      setState(() {
        busy = false;
        revision++;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Access requests'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: busy ? null : () => setState(() => revision++),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: SafeArea(
      child: Fetch(
        widget.store.pendingAccounts,
        (accounts) => ListView(
          padding: const EdgeInsets.all(22),
          children: [
            if (accounts.isEmpty)
              const Text('No verified accounts are waiting for approval.')
            else
              const Text(
                'Only verified accounts appear here. Review each request before granting access.',
              ),
            if (busy) const LinearProgressIndicator(),
            for (final account in accounts) ...[
              const SizedBox(height: 20),
              Text(
                account['verified_email'],
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SelectableText(account['account_id']),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: busy ? null : () => approve(account),
                  child: const Text('Review request'),
                ),
              ),
              const Divider(),
            ],
          ],
        ),
        key: ValueKey(revision),
      ),
    ),
  );
}

class ChangePassword extends StatefulWidget {
  final Store store;
  const ChangePassword(this.store, {super.key});
  @override
  State<ChangePassword> createState() => _ChangePassword();
}

class _ChangePassword extends State<ChangePassword> {
  String current = '', next = '', repeat = '', error = '';
  bool saving = false;
  Future<void> save() async {
    if (saving) return;
    if (current.isEmpty ||
        next.length < 12 ||
        next != repeat ||
        next == current) {
      setState(
        () => error = 'Enter your current password and a different password of at least 12 characters twice.',
      );
      return;
    }
    setState(() {
      saving = true;
      error = '';
    });
    try {
      await widget.store.changePassword(current, next);
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(() {
          saving = false;
          error = 'Could not update. Check your current password and connection, then try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Change password')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Text(
            'Choose a password of at least 12 characters. Other devices may need to sign in again.',
          ),
          for (final label in [
            'Current password',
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
