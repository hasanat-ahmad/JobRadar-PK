import '../../../core/time_labels.dart';

/// Where an application stands. The first five form the progress bar.
enum Stage {
  toApply('To apply', 'INTERESTED'),
  applied('Applied', 'APPLIED'),
  test('Test', 'ASSESSMENT'),
  interview('Interview', 'INTERVIEW'),
  offer('Offer', 'OFFER'),
  rejected('Rejected', 'REJECTED'),
  withdrawn('Withdrawn', 'WITHDRAWN');

  const Stage(this.label, this.code);
  final String label, code;

  static const steps = [toApply, applied, test, interview, offer];

  bool get closed => this == rejected || this == withdrawn;

  /// The step after this one, or null at the end.
  Stage? get next =>
      closed || this == offer ? null : steps[steps.indexOf(this) + 1];

  /// Older entries used SAVED for a job that was not applied to yet.
  List<String> get codes => this == toApply ? [code, 'SAVED'] : [code];

  static Stage? parse(Object? code) =>
      values.where((s) => s.codes.contains(code)).firstOrNull;
}

/// The user's private record for one job.
class Application {
  final Stage stage;
  final String notes;
  final DateTime? appliedAt;
  const Application(this.stage, {this.notes = '', this.appliedAt});

  static Application? fromRow(Map<String, dynamic> r) {
    final stage = Stage.parse(r['application_status']);
    return stage == null
        ? null
        : Application(
            stage,
            notes: r['notes'] ?? '',
            appliedAt: parseTime(r['applied_at']),
          );
  }

  /// Moves to [stage]. The first move to Applied records the time.
  Application moveTo(Stage stage, {String? notes, required DateTime now}) =>
      Application(
        stage,
        notes: notes ?? this.notes,
        appliedAt: appliedAt ?? (stage == Stage.applied ? now : null),
      );
}
