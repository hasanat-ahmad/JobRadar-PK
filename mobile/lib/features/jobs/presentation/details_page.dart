import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/links.dart';
import '../../../core/widgets.dart';
import '../../insights/compare_skills_page.dart';
import '../domain/application.dart';
import '../domain/job.dart';
import '../domain/jobs_repository.dart';
import 'details_cubit.dart';
import 'job_row.dart';
import 'stage_progress.dart';

class DetailsPage extends StatefulWidget {
  final JobsRepository jobs;
  final String id;
  const DetailsPage(this.jobs, this.id, {super.key});
  @override
  State<DetailsPage> createState() => _DetailsPage();
}

class _DetailsPage extends State<DetailsPage> {
  late final cubit = DetailsCubit(widget.jobs, widget.id)..load();

  @override
  void dispose() {
    cubit.close();
    super.dispose();
  }

  Future<void> editTracking(Application? current) async {
    final choice = await showTracking(context, current);
    if (!mounted || choice == null) return;
    await guard(
      context,
      () => switch (choice) {
        SaveTracking(:final stage, :final notes) => cubit.track(
          stage,
          notes: notes,
        ),
        StopTracking() => cubit.stopTracking(),
      },
    );
  }

  Future<void> share(Job job) async {
    final link = safeLink(job.applyUrl);
    if (link == null) throw const FormatException();
    await SharePlus.instance.share(ShareParams(uri: link));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<DetailsCubit, DetailsState>(
    bloc: cubit,
    builder: (context, state) {
      final details = state.details;
      final job = details?.job;
      return Scaffold(
        appBar: AppBar(
          actions: [
            if (job != null) ...[
              IconButton(
                tooltip: 'Share',
                onPressed: () => guard(context, () => share(job)),
                icon: const Icon(Icons.ios_share),
              ),
              IconButton(
                tooltip: job.saved ? 'Remove from saved' : 'Save',
                onPressed: () => guard(context, cubit.toggleSaved),
                icon: Icon(job.saved ? Icons.bookmark : Icons.bookmark_outline),
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
        body: details != null
            ? body(details)
            : state.failed
            ? Retry(cubit.load)
            : const Center(child: CircularProgressIndicator()),
        bottomNavigationBar: job == null ? null : actions(job),
      );
    },
  );

  Widget body(JobDetails details) {
    final text = Theme.of(context).textTheme;
    final job = details.job;
    final application = job.application;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(
          padding: EdgeInsets.fromLTRB(gutter(context), 8, gutter(context), 28),
          children: [
            Text(job.company),
            const SizedBox(height: 6),
            Semantics(
              header: true,
              child: Text(job.title, style: text.headlineLarge),
            ),
            const SizedBox(height: 24),
            if (application != null) ...[
              StageProgress(
                application,
                onMove: (stage) => guard(context, () => cubit.track(stage)),
                onEdit: () => editTracking(application),
              ),
              const SizedBox(height: 12),
            ],
            Divider(color: Theme.of(context).colorScheme.onSurface),
            for (final (label, value) in details.facts)
              FactRow(label, Text(value, style: text.bodyLarge)),
            FactRow(
              'Source',
              Align(alignment: Alignment.centerLeft, child: SourceLink(job)),
              padded: false,
            ),
            if (job.skills.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Skills', style: text.titleMedium),
              const SizedBox(height: 6),
              Text(job.skills.join(', '), style: text.bodyLarge),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => CompareSkills(job)),
                  ),
                  child: const LinkText('Compare skills'),
                ),
              ),
            ],
            if (details.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('About the role', style: text.titleMedium),
              const SizedBox(height: 6),
              Description(details.description),
            ],
            const SizedBox(height: 24),
            const Text(
              'The location shows who can apply. The employer may be based elsewhere.',
            ),
          ],
        ),
      ),
    );
  }

  Widget? actions(Job job) {
    final untracked = job.application == null;
    if (!job.active && !untracked) return null;
    final started = !untracked && job.application!.stage != Stage.toApply;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(gutter(context), 12, gutter(context), 16),
        child: Row(
          spacing: 10,
          children: [
            if (job.active)
              Expanded(
                child: FilledButton(
                  onPressed: () => guard(context, () => openLink(job.applyUrl)),
                  child: Text(
                    '${started ? 'Open' : 'Apply'} on ${job.provider}',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            if (untracked)
              OutlinedButton(
                onPressed: () => editTracking(null),
                child: const Text('Track'),
              ),
          ],
        ),
      ),
    );
  }
}

class FactRow extends StatelessWidget {
  final String label;
  final Widget value;
  final bool padded;
  const FactRow(this.label, this.value, {this.padded = true, super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(vertical: padded ? 10 : 0),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Row(
      crossAxisAlignment: padded
          ? CrossAxisAlignment.baseline
          : CrossAxisAlignment.center,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SizedBox(width: 104, child: Text(label)),
        Expanded(child: value),
      ],
    ),
  );
}

/// Listings can run to pages, so long ones start folded.
class Description extends StatefulWidget {
  final String text;
  const Description(this.text, {super.key});
  @override
  State<Description> createState() => _Description();
}

class _Description extends State<Description> {
  static const limit = 480;
  late bool open = widget.text.length <= limit + 120;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    if (open) return SelectableText(widget.text, style: style);
    final cut = widget.text.lastIndexOf(' ', limit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${widget.text.substring(0, cut > 0 ? cut : limit)}…',
          style: style,
        ),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          onPressed: () => setState(() => open = true),
          child: const LinkText('Read more'),
        ),
      ],
    );
  }
}
