import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets.dart';
import '../jobs/data/store.dart';
import '../jobs/domain/jobs.dart';
import '../jobs/domain/source_health.dart';

class Summary extends StatelessWidget {
  final Store store;
  const Summary(this.store, {super.key});
  @override
  Widget build(BuildContext context) => Fetch(
    store.overview,
    (r) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Opportunities',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final key in [
              'active',
              'today',
              'mobile',
              'ai',
              'internships',
              'remote',
            ])
              Container(
                width: 146,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${r[key]}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      key == 'today'
                          ? 'Found today'
                          : key == 'ai'
                          ? 'AI / ML'
                          : key.toUpperCase(),
                    ),
                  ],
                ),
              ),
          ],
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            '${r["monitored"]} monitored · ${r["attention"]} stale or failing',
          ),
          subtitle: Text('Last success  ${stamp(r["sync"])}'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/sources'),
        ),
        Text(
          'Latest discoveries',
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ],
    ),
  );
}

class Sources extends StatelessWidget {
  final Store store;
  const Sources(this.store, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Source health')),
    body: Fetch(
      store.sources,
      (rows) => ListView(children: [for (final row in rows) SourceTile(row)]),
    ),
  );
}

class SourceTile extends StatelessWidget {
  const SourceTile(this.row, {super.key});
  final RowData row;

  @override
  Widget build(BuildContext context) {
    final status = row.healthAt(DateTime.now());
    return ListTile(
      leading: Icon(switch (status) {
        SourceHealth.pending => Icons.pause_circle_outline,
        SourceHealth.waiting => Icons.schedule,
        SourceHealth.healthy => Icons.check_circle_outline,
        SourceHealth.failed || SourceHealth.overdue => Icons.warning_amber,
      }),
      title: Text('${row["name"]} · ${row["source_type"]}'),
      subtitle: Text(
        status == SourceHealth.pending
            ? 'Disabled · ${row["compliance_status"]}'
            : '${status.label} · ${row.cadence}\n'
                  '${row["job_count"]} matches · ${row["consecutive_failures"]} failures\n'
                  'Attempt  ${stamp(row["last_attempt_at"])}\n'
                  'Success  ${stamp(row["last_success_at"])}',
      ),
    );
  }
}
