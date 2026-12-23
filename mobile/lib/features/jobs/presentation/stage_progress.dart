import 'package:material_ui/material_ui.dart';

import '../../../core/time_labels.dart';
import '../../../core/widgets.dart';
import '../domain/application.dart';

/// Five segments, filled up to the current step. Empty once closed.
class StageBar extends StatelessWidget {
  final Stage stage;
  final bool labels;
  const StageBar(this.stage, {this.labels = false, super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reached = Stage.steps.indexOf(stage);
    return Semantics(
      label: stage.closed
          ? 'Application ${stage.label.toLowerCase()}'
          : 'Stage ${reached + 1} of ${Stage.steps.length}, ${stage.label}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 5,
        children: [
          for (final (i, step) in Stage.steps.indexed)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Container(
                    height: 4,
                    color: i <= reached
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                  if (labels)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        step.label,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: i == reached
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: i <= reached
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The application panel on the job page.
class StageProgress extends StatelessWidget {
  final Application application;
  final ValueChanged<Stage> onMove;
  final VoidCallback onEdit;
  const StageProgress(
    this.application, {
    required this.onMove,
    required this.onEdit,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stage = application.stage;
    final next = stage.next;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StageBar(stage, labels: true),
        if (stage.closed)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text(stage.label, style: text.titleMedium),
          ),
        if (application.appliedAt != null && stage != Stage.toApply)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Text('Applied ${dateLabel(application.appliedAt!)}'),
          ),
        if (application.notes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(application.notes, style: text.bodyLarge),
          ),
        Wrap(
          spacing: 24,
          children: [
            if (next != null)
              _Action(
                'Move to ${next.label.toLowerCase()}',
                () => onMove(next),
              ),
            _Action('Edit', onEdit),
          ],
        ),
      ],
    );
  }
}

class _Action extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  const _Action(this.label, this.onPressed);
  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      padding: EdgeInsets.zero,
      alignment: Alignment.centerLeft,
    ),
    onPressed: onPressed,
    child: LinkText(label),
  );
}

/// What the user chose in the tracking sheet.
sealed class TrackChoice {}

class SaveTracking extends TrackChoice {
  final Stage stage;
  final String notes;
  SaveTracking(this.stage, this.notes);
}

class StopTracking extends TrackChoice {}

Future<TrackChoice?> showTracking(BuildContext context, Application? current) =>
    showModalBottomSheet<TrackChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      useRootNavigator: true,
      constraints: sheetSize(context),
      builder: (_) => _TrackSheet(current),
    );

class _TrackSheet extends StatefulWidget {
  final Application? current;
  const _TrackSheet(this.current);
  @override
  State<_TrackSheet> createState() => _TrackSheetState();
}

class _TrackSheetState extends State<_TrackSheet> {
  late Stage stage = widget.current?.stage ?? Stage.toApply;
  late String notes = widget.current?.notes ?? '';

  Future<void> stop() async {
    final ok = await confirm(
      context,
      title: 'Stop tracking?',
      body: 'This removes the stage and deletes your notes for this job.',
      action: 'Stop tracking',
    );
    if (ok && mounted) Navigator.pop(context, StopTracking());
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.fromLTRB(
      gutter(context),
      0,
      gutter(context),
      24 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Your application',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        ChoiceGroup('Stage', [
          for (final s in Stage.values)
            ChoiceChip(
              label: Text(s.label),
              selected: s == stage,
              onSelected: (_) => setState(() => stage = s),
            ),
        ]),
        const SizedBox(height: 20),
        TextFormField(
          initialValue: notes,
          maxLength: 4000,
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Private notes',
            alignLabelWithHint: true,
          ),
          onChanged: (v) => notes = v,
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () =>
              Navigator.pop(context, SaveTracking(stage, notes.trim())),
          child: const Text('Save'),
        ),
        if (widget.current != null)
          TextButton(onPressed: stop, child: const Text('Stop tracking')),
      ],
    ),
  );
}
