import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../core/widgets.dart';
import '../jobs/domain/job.dart';
import '../notifications/push.dart';
import '../notifications/reminders.dart';
import 'preferences.dart';

class SettingsPage extends StatelessWidget {
  final Services services;
  final Push push;
  final Reminders reminders;
  final ValueChanged<ThemeMode> theme;
  const SettingsPage(
    this.services,
    this.push,
    this.reminders,
    this.theme, {
    super.key,
  });
  @override
  Widget build(BuildContext context) => Fetch(
    () async =>
        (await services.account.preferences(), await reminders.choices()),
    (saved) => _Form(services, push, reminders, theme, saved.$1, saved.$2),
  );
}

class _Form extends StatefulWidget {
  final Services services;
  final Push push;
  final Reminders reminders;
  final ValueChanged<ThemeMode> theme;
  final Preferences saved;
  final ReminderChoices remind;
  const _Form(
    this.services,
    this.push,
    this.reminders,
    this.theme,
    this.saved,
    this.remind,
  );
  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late Preferences saved = widget.saved, draft = widget.saved;
  late ReminderChoices savedRemind = widget.remind, remind = widget.remind;
  bool saving = false;

  /// Null until loaded; the count is only a help, so failures stay quiet.
  List<Job>? jobs;

  @override
  void initState() {
    super.initState();
    widget.services.jobs
        .alertable()
        .then((all) {
          if (mounted) setState(() => jobs = all);
        })
        .catchError((Object _) {});
  }

  void edit(Preferences next) => setState(() => draft = next);

  Future<void> save() async {
    if (saving) return;
    setState(() => saving = true);
    final next = draft, nextRemind = remind;
    try {
      if (next.notify != saved.notify) {
        await (next.notify ? widget.push.enable() : widget.push.revoke());
      }
      await widget.services.account.savePreferences(next);
      saved = next;
      if (mounted) widget.theme(ThemeMode.values.byName(next.theme));
      var allowed = true;
      if (nextRemind != savedRemind) {
        allowed = await widget.reminders.choose(nextRemind);
        savedRemind = nextRemind;
      }
      if (!mounted) return;
      message(
        context,
        allowed ? 'Preferences saved' : 'Saved. To get reminders, allow notifications for JobRadar in your phone settings.',
      );
    } catch (_) {
      if (mounted) {
        message(
          context,
          next.notify && !saved.notify
              ? 'Could not turn on alerts. Allow notifications for JobRadar and try again.'
              : 'Could not save. Check your connection.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> signOut() async {
    await widget.push.revoke();
    await widget.reminders.clear();
    await widget.services.account.signOut();
  }

  Future<void> deleteAccount() async {
    final ok = await confirm(
      context,
      title: 'Delete your account?',
      body: 'Your saved jobs, applications, notes and preferences are deleted permanently.',
      action: 'Delete',
    );
    if (!ok) return;
    await widget.push.revoke();
    await widget.reminders.clear();
    await widget.services.account.delete();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(gutter(context), 25, gutter(context), 32),
      children: [
        Semantics(
          header: true,
          child: Text('Settings', style: text.headlineLarge),
        ),
        const SizedBox(height: 18),
        Divider(color: Theme.of(context).colorScheme.onSurface),
        link('Job insights', '/insights'),
        link('Source health', '/sources'),
        ListTile(
          title: const Text('Change password'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () async {
            final changed = await context.push<bool>('/password');
            if (context.mounted && changed == true) {
              message(context, 'Password updated');
            }
          },
        ),
        const Divider(),
        const SizedBox(height: 32),
        Text('Appearance', style: text.titleLarge),
        ChoiceGroup('Theme', [
          for (final mode in ThemeMode.values)
            ChoiceChip(
              label: Text(switch (mode) {
                ThemeMode.system => 'Same as phone',
                ThemeMode.light => 'Light',
                ThemeMode.dark => 'Dark',
              }),
              selected: draft.theme == mode.name,
              onSelected: (_) => edit(draft.copyWith(theme: mode.name)),
            ),
        ]),
        const SizedBox(height: 36),
        Text('Reminders', style: text.titleLarge),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Remind me before jobs close'),
          subtitle: const Text(
            'Two days before, for jobs you saved or marked To apply.',
          ),
          value: remind.closing,
          onChanged: (on) =>
              setState(() => remind = (closing: on, followUp: remind.followUp)),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Remind me to follow up'),
          subtitle: const Text(
            'A week after you apply, if the job is still marked Applied.',
          ),
          value: remind.followUp,
          onChanged: (on) =>
              setState(() => remind = (closing: remind.closing, followUp: on)),
        ),
        const SizedBox(height: 36),
        Text('Job alerts', style: text.titleLarge),
        if (Push.configured) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Notify on this phone'),
            value: draft.notify,
            onChanged: (on) => edit(draft.copyWith(notify: on)),
          ),
          ChoiceGroup('How often', [
            for (final (label, daily) in [
              ('As they arrive', false),
              ('Once a day', true),
            ])
              ChoiceChip(
                label: Text(label),
                selected: draft.daily == daily,
                onSelected: (_) => edit(draft.copyWith(daily: daily)),
              ),
          ]),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text('Alerts are not available in this build.'),
          ),
        const SizedBox(height: 16),
        const Text(
          'Choose what to be alerted about. Leave a group empty for any.',
        ),
        for (final rule in AlertRule.values)
          rule.choices.isEmpty ? typedRule(rule) : chosenRule(rule),
        if (jobs case final all?) matching(all),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(saving ? 'Saving…' : 'Save preferences'),
        ),
        const SizedBox(height: 28),
        const Divider(),
        ListTile(
          title: const Text('Sign out'),
          onTap: () => guard(context, signOut),
        ),
        const Divider(),
        ListTile(
          title: const Text('Delete account and data'),
          textColor: Theme.of(context).colorScheme.error,
          onTap: () => guard(context, deleteAccount),
        ),
      ],
    );
  }

  Widget matching(List<Job> all) {
    final colors = Theme.of(context).colorScheme;
    final count = all.where(draft.wouldAlert).length;
    final places = draft.rules[AlertRule.locations] ?? const [];
    final placeIsWhy =
        count == 0 &&
        places.isNotEmpty &&
        all.any(
          draft
              .copyWith(rules: {...draft.rules, AlertRule.locations: const []})
              .wouldAlert,
        );
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Text(
        [
          '$count of ${all.length} current jobs match these choices.',
          if (placeIsWhy) 'Most listings say "Pakistan" rather than a city, so try that or leave locations empty.',
        ].join(' '),
        style: count == 0 ? TextStyle(color: colors.error) : null,
      ),
    );
  }

  Widget link(String title, String path) => Column(
    children: [
      ListTile(
        title: Text(title),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(path),
      ),
      const Divider(),
    ],
  );

  Widget chosenRule(AlertRule rule) {
    final current = draft.rules[rule] ?? const [];
    final known = rule.choices.values.expand((v) => v).toSet();
    return ChoiceGroup(rule.label, [
      for (final MapEntry(key: label, value: values) in {
        ...rule.choices,
        // Keep values typed in an older version visible and removable.
        for (final v in current)
          if (!known.contains(v)) v: [v],
      }.entries)
        FilterChip(
          label: Text(label),
          // Unlike ChoiceChip, this ignores the theme's selected text style.
          labelStyle: values.any(current.contains)
              ? ChipTheme.of(context).secondaryLabelStyle
              : null,
          selected: values.any(current.contains),
          onSelected: (_) => edit(draft.toggle(rule, values)),
        ),
    ]);
  }

  Widget typedRule(AlertRule rule) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: TextFormField(
      initialValue: draft.rules[rule]?.join(', '),
      decoration: InputDecoration(labelText: rule.label),
      onChanged: (v) => edit(
        draft.copyWith(
          rules: {
            ...draft.rules,
            rule: textList([for (final s in v.split(',')) s.trim()]),
          },
        ),
      ),
    ),
  );
}
