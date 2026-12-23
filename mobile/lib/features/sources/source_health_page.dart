import 'package:material_ui/material_ui.dart';

import '../../core/time_labels.dart';
import '../../core/widgets.dart';
import 'source_health.dart';
import 'sources_repository.dart';

class SourceHealthPage extends StatelessWidget {
  final SourcesRepository sources;
  const SourceHealthPage(this.sources, {super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Source health')),
    body: Fetch(sources.all, (all) {
      final active = all.where((s) => s.enabled);
      final pending = all.where((s) => !s.enabled);
      return ListView(
        padding: EdgeInsets.fromLTRB(gutter(context), 8, gutter(context), 32),
        children: [
          for (final source in active) ...[SourceTile(source), const Divider()],
          if (pending.isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              'Waiting for permission',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(pending.map((s) => s.name).join(', ')),
          ],
        ],
      );
    }),
  );
}

class SourceTile extends StatelessWidget {
  final JobSource source;
  const SourceTile(this.source, {super.key});

  @override
  Widget build(BuildContext context) {
    final health = source.healthAt(DateTime.now());
    return ListTile(
      title: Text(source.name),
      subtitle: Text(
        '${source.jobCount} matches, ${source.cadence.toLowerCase()}\n'
        'Last success: ${stamp(source.lastSuccess)}'
        '${source.failures > 0 ? '\nLast attempt: ${stamp(source.lastAttempt)}, ${source.failures} failed in a row' : ''}',
      ),
      trailing: Text(
        health.label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: health.needsAttention
              ? Theme.of(context).colorScheme.error
              : Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
