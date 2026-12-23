import 'package:material_ui/material_ui.dart';

import '../../core/widgets.dart';
import '../jobs/domain/job.dart';
import 'analysis.dart';

class CompareSkills extends StatefulWidget {
  final Job job;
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
          padding: EdgeInsets.all(gutter(context)),
          children: [
            Text(
              widget.job.title,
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
                      final compared = SkillMatch(
                        widget.job.skills,
                        resume.text,
                      );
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
