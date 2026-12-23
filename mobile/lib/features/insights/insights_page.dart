import 'package:material_ui/material_ui.dart';

import '../../app/services.dart';
import '../../core/widgets.dart';
import '../jobs/domain/job.dart';
import 'analysis.dart';

class InsightsPage extends StatelessWidget {
  final Services services;
  const InsightsPage(this.services, {super.key});

  static final _groups = <(String, Iterable<String?> Function(Job))>[
    ('Skills mentioned', (j) => j.skills),
    ('Employers', (j) => [j.company]),
    ('Experience', (j) => [j.experience]),
    ('Work arrangements', (j) => [j.workMode]),
    ('Eligible locations', (j) => [j.location]),
    ('Employment types', (j) => [j.employment]),
  ];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Job insights')),
      body: SafeArea(
        child: Fetch(
          () => (services.sources.overview(), services.jobs.sample()).wait,
          (data) {
            final (totals, jobs) = data;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                gutter(context),
                8,
                gutter(context),
                32,
              ),
              children: [
                Text('${totals.active} active jobs', style: text.headlineLarge),
                const SizedBox(height: 16),
                for (final (label, value) in [
                  ('Found today', totals.today),
                  ('Mobile', totals.mobile),
                  ('AI/ML', totals.ai),
                  ('Internships', totals.internships),
                  ('Remote', totals.remote),
                ])
                  _Count(label, value),
                const SizedBox(height: 28),
                const Text(
                  'Below: up to 100 recent jobs from the monitored sources. Missing details are not counted, and a job can list several skills.',
                ),
                for (final (title, read) in _groups)
                  if (topValues(jobs, read) case final top
                      when top.isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Text(title, style: text.titleMedium),
                    for (final MapEntry(:key, :value) in top)
                      _Count(key, value),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Count extends StatelessWidget {
  final String label;
  final int value;
  const _Count(this.label, this.value);
  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(title: Text(label), trailing: Text('$value')),
      const Divider(),
    ],
  );
}
