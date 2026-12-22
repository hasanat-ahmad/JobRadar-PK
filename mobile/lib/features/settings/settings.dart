import 'accounts.dart';
import '../insights/insights.dart';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../jobs/data/store.dart';
import '../jobs/domain/jobs.dart';
import '../notifications/push.dart';

class Settings extends StatefulWidget {
  final Store store;
  final Push push;
  final ValueChanged<ThemeMode> theme;
  const Settings(this.store, this.push, this.theme, {super.key});
  @override
  State<Settings> createState() => _Settings();
}

class _Settings extends State<Settings> {
  late Future<bool> owner = widget.store.isOwner();
  final RowData values = {};
  bool saving = false;
  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    try {
      if (values['notification_enabled'] == true) {
        await widget.push.enable();
      }
      if (values['notification_enabled'] == false) {
        await widget.push.revoke();
      }
      await widget.store.update(values);
      if (!mounted) return;
      if (values['theme'] != null) {
        widget.theme(ThemeMode.values.byName(values['theme']));
      }
      message(
        context,
        values['notification_enabled'] == true && widget.push.current != null
            ? 'Android registered for job alerts'
            : 'Preferences saved',
      );
    } catch (_) {
      if (mounted) {
        message(
          context,
          values['notification_enabled'] == true
              ? 'Could not enable alerts. Check Android notification permission and try again.'
              : 'Could not save. Check your connection.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> logout({bool delete = false}) async {
    if (delete) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text(
            'Permanently delete your account and private data?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete permanently'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    await widget.push.revoke();
    if (delete) await widget.store.client.rpc('delete_self');
    await widget.store.client.auth.signOut();
  }

  @override
  Widget build(BuildContext context) => Fetch(
    widget.store.preferences,
    (r) => ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ListTile(
          title: const Text('Job insights'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => Insights(widget.store)),
          ),
        ),
        ListTile(
          title: const Text('Source health'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/sources'),
        ),
        FutureBuilder<bool>(
          future: owner,
          builder: (context, state) {
            if (state.hasError) {
              return TextButton(
                onPressed: () => setState(() => owner = widget.store.isOwner()),
                child: const Text('Check account access again'),
              );
            }
            if (state.data != true) return const SizedBox.shrink();
            return ListTile(
              title: const Text('Access requests'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => Approvals(widget.store)),
              ),
            );
          },
        ),
        ListTile(
          title: const Text('Change password'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final ok = await Navigator.push<bool>(
              context,
              MaterialPageRoute(builder: (_) => ChangePassword(widget.store)),
            );
            if (context.mounted && ok == true) {
              message(context, 'Password updated');
            }
          },
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          decoration: const InputDecoration(labelText: 'Appearance'),
          initialValue: r['theme'] ?? 'system',
          items: [
            for (final t in ThemeMode.values)
              DropdownMenuItem(value: t.name, child: Text(t.name)),
          ],
          onChanged: (v) => values['theme'] = v,
        ),
        const SizedBox(height: 20),
        Text('New job alerts', style: Theme.of(context).textTheme.titleLarge),
        if (Push.configured) ...[
          StatefulBuilder(
            builder: (context, change) => SwitchListTile(
              title: const Text('Notify on this device'),
              subtitle: Text(
                widget.push.current != null
                    ? 'Registered on Android'
                    : 'Save to register or update this device.',
              ),
              value:
                  values['notification_enabled'] ??
                  r['notification_enabled'] ??
                  false,
              onChanged: (v) =>
                  change(() => values['notification_enabled'] = v),
            ),
          ),
          DropdownButtonFormField<String>(
            initialValue: r['notification_frequency'] ?? 'SYNC',
            items: [
              for (final t in ['SYNC', 'DAILY'])
                DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) => values['notification_frequency'] = v,
          ),
        ] else
          const Text('Push requires a Firebase-configured Android build.'),
        const SizedBox(height: 12),
        const Text('Separate choices with commas. Leave blank for any.'),
        for (final e in const {
          'categories': 'Categories (AI_ML, MOBILE_DEVELOPMENT)',
          'locations': 'Locations',
          'work_modes': 'Work modes (Remote, Hybrid, Onsite)',
          'experience_levels': 'Experience (Junior, Internship, Senior)',
          'employment_types': 'Employment (Full Time, Contract)',
        }.entries)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: TextFormField(
              initialValue: r['preferred_${e.key}']?.join(', '),
              decoration: InputDecoration(labelText: e.value),
              onChanged: (v) => values['preferred_${e.key}'] = v
                  .split(',')
                  .map((s) => s.trim())
                  .where((s) => s.isNotEmpty)
                  .toSet()
                  .toList(),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(saving ? 'Saving…' : 'Save preferences'),
        ),
        TextButton(
          onPressed: () => guard(context, logout),
          child: const Text('Sign out'),
        ),
        TextButton(
          onPressed: () => guard(context, () => logout(delete: true)),
          child: const Text('Delete account and data'),
        ),
      ],
    ),
  );
}
