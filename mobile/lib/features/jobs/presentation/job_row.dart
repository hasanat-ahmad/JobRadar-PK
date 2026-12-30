import 'package:material_ui/material_ui.dart';

import '../../../core/time_labels.dart';
import '../../../core/widgets.dart';
import '../domain/job.dart';
import 'stage_progress.dart';

class JobRow extends StatelessWidget {
  final Job job;
  final VoidCallback onOpen, onSave;
  const JobRow(
    this.job, {
    required this.onOpen,
    required this.onSave,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final application = job.application;
    final now = DateTime.now();
    final closes = job.active && job.awaitsApplying
        ? closesLabel(job.expiresAt, now)
        : null;
    final details = [
      job.company,
      ?(application?.stage.label ?? job.experience ?? job.workMode)
          ?.toLowerCase(),
      ?job.closedLabel,
      // A deadline matters more than the age, and both rarely fit.
      closes ?? elapsedLabel(job.discoveredAt, now),
    ].where((s) => s.isNotEmpty).join(', ');
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: theme.dividerColor)),
      ),
      child: InkWell(
        onTap: onOpen,
        // The bookmark sits beside the title, so the details get the full width.
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 48),
                    child: Text(job.title, style: theme.textTheme.titleMedium),
                  ),
                  if (application != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 2),
                      child: SizedBox(
                        width: 150,
                        child: StageBar(application.stage),
                      ),
                    ),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    children: [Text(details), SourceLink(job)],
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                tooltip: job.saved ? 'Remove from saved' : 'Save',
                onPressed: onSave,
                color: job.saved
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurfaceVariant,
                icon: Icon(
                  job.saved ? Icons.bookmark : Icons.bookmark_outline,
                  size: 22,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Providers require a visible, linked credit wherever a listing is shown.
class SourceLink extends StatelessWidget {
  final Job job;
  const SourceLink(this.job, {super.key});
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => guard(context, () => openLink(job.applyUrl)),
    style: TextButton.styleFrom(
      padding: EdgeInsets.zero,
      minimumSize: const Size(48, 44),
      alignment: Alignment.centerLeft,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      foregroundColor: Theme.of(context).colorScheme.onSurfaceVariant,
      textStyle: const TextStyle(fontFamily: 'Schibsted Grotesk', fontSize: 14),
    ),
    child: LinkText(job.provider),
  );
}

class JobRowPlaceholder extends StatelessWidget {
  const JobRowPlaceholder({super.key});
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Container(
      height: 80,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 10,
        children: [
          Container(width: 220, height: 16, color: color),
          Container(width: 140, height: 12, color: color),
        ],
      ),
    );
  }
}
