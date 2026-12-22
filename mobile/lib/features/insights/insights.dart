import 'package:material_ui/material_ui.dart';

import '../../core/widgets.dart';
import '../jobs/data/store.dart';
import '../jobs/domain/jobs.dart';
import 'analysis.dart';

class Insights extends StatelessWidget {
  final Store store;
  const Insights(this.store, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Job insights')),
    body: SafeArea(
      child: Fetch(
        store.sample,
        (rows) => ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              '${rows.length} active jobs',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Based on up to 100 recent listings from monitored sources. Counts exclude missing fields. A job can list several skills.',
            ),
            for (final group in const {
              'skills': 'Skills mentioned',
              'company': 'Employers',
              'experience_level': 'Experience',
              'work_mode': 'Work arrangements',
              'location': 'Eligible locations',
              'employment_type': 'Employment types',
            }.entries)
              if (topValues(rows, group.key).isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  group.value,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                for (final entry in topValues(rows, group.key)) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(entry.key),
                    trailing: Text('${entry.value}'),
                  ),
                  const Divider(),
                ],
              ],
          ],
        ),
      ),
    ),
  );
}

class CompareSkills extends StatefulWidget {
  final RowData job;
  const CompareSkills(this.job, {super.key});
  @override
  State<CompareSkills> createState() => _CompareSkills();
}

class _CompareSkills extends State<CompareSkills> {
  SkillMatch? result;
  final resume = TextEditingController();
  @override
  void dispose() {
    resume.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final match = result;
    return Scaffold(
      appBar: AppBar(title: const Text('Compare skills')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              widget.job['title'],
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            const Text(
              'Paste skills or résumé text without contact details. JobRadar processes it on this device and clears the field after comparison.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: resume,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              minLines: 3,
              maxLines: 6,
              maxLength: 20000,
              decoration: const InputDecoration(
                labelText: 'Skills or résumé text',
              ),
              onChanged: (_) => setState(() => result = null),
            ),
            FilledButton(
              onPressed: resume.text.trim().isEmpty
                  ? null
                  : () {
                      final compared = SkillMatch(widget.job, resume.text);
                      resume.clear();
                      FocusScope.of(context).unfocus();
                      setState(() => result = compared);
                    },
              child: const Text('Compare on device'),
            ),
            if (match != null) ...[
              const SizedBox(height: 20),
              Text(
                '${match.percent}% skill overlap',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const Text(
                'Each listed skill counts equally. This measures exact terms only, not hiring chances.',
              ),
              for (final group in {
                'Found in your text': match.found,
                'Not found in your text': match.missing,
              }.entries) ...[
                const SizedBox(height: 18),
                Text(group.key, style: Theme.of(context).textTheme.titleMedium),
                Text(group.value.isEmpty ? 'None' : group.value.join(' · ')),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
