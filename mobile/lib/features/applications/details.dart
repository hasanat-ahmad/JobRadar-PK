import '../insights/insights.dart';
import '../insights/analysis.dart';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/widgets.dart';
import '../jobs/domain/jobs.dart';
import '../jobs/data/store.dart';

class Details extends StatefulWidget {
  final Store store;
  final String id;
  const Details(this.store, this.id, {super.key});
  @override
  State<Details> createState() => _Details();
}

class _Details extends State<Details> {
  int version = 0;
  Future<void> track(RowData r) async {
    String stage = r['application_status'] ?? 'INTERESTED',
        notes = r['notes'] ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Track application'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: stage,
                items: [
                  for (final s in stages)
                    DropdownMenuItem(value: s, child: Text(s)),
                ],
                onChanged: (v) => stage = v!,
              ),
              TextFormField(
                initialValue: notes,
                maxLength: 4000,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Private notes'),
                onChanged: (v) => notes = v,
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.store.track(widget.id, stage, notes, r['applied_at']);
      if (mounted) setState(() => version++);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Job details')),
    body: Fetch(
      () => widget.store.details(widget.id),
      (r) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(r['company']),
          Text(r['title'], style: Theme.of(context).textTheme.headlineMedium),
          Credit(r),
          if (skillsOf(r).isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.compare_arrows),
                label: const Text('Compare skills'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => CompareSkills(r)),
                ),
              ),
            ),
          Wrap(
            spacing: 8,
            children: [
              if (r['status'] == 'ACTIVE')
                FilledButton(
                  onPressed: () =>
                      guard(context, () => openLink(r['apply_url'])),
                  child: const Text('Apply externally'),
                ),
              OutlinedButton(
                onPressed: () => guard(context, () => track(r)),
                child: const Text('Track application'),
              ),
              IconButton(
                tooltip: 'Bookmark',
                onPressed: () => guard(context, () async {
                  await widget.store.bookmark(widget.id, !r['saved']);
                  if (mounted) setState(() => version++);
                }),
                icon: Icon(
                  r['saved'] ? Icons.bookmark : Icons.bookmark_outline,
                ),
              ),
              IconButton(
                tooltip: 'Share link',
                onPressed: () => guard(context, () async {
                  await SharePlus.instance.share(
                    ShareParams(uri: safeLink(r['apply_url'])!),
                  );
                }),
                icon: const Icon(Icons.share_outlined),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Location indicates eligibility. Employer location requires separate verification.',
          ),
          for (final key in [
            'status',
            'application_status',
            'applied_at',
            'tracked_at',
            'notes',
            'location',
            'country',
            'work_mode',
            'employment_type',
            'experience_level',
            'minimum_experience',
            'maximum_experience',
            'skills',
            'salary_min',
            'salary_max',
            'salary_currency',
            'salary_period',
            'posted_at',
            'expires_at',
            'discovered_at',
            'last_verified_at',
            'last_seen_at',
            'updated_at',
            'sources',
            'category',
            'classification_reasons',
            'classification_confidence',
            'employer_status',
            'apply_url',
            'description',
          ])
            if (r[key] != null)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: SelectableText.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${key.replaceAll("_", " ").toUpperCase()}\n',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      TextSpan(
                        text: key.endsWith('_at')
                            ? stamp(r[key])
                            : r[key] is List
                            ? r[key].join(', ')
                            : r[key].toString(),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
      key: ValueKey(version),
    ),
  );
}
