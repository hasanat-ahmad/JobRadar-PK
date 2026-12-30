import '../../../core/time_labels.dart';
import 'application.dart';

typedef RowData = Map<String, dynamic>;

/// A job as it appears in lists.
class Job {
  final String id, title, company, attribution, applyUrl, status;
  final String? category, location, workMode, experience, employment, currency;
  final num? salaryMin, salaryMax;
  final DateTime? postedAt, discoveredAt, verifiedAt, expiresAt;
  final List<String> skills;
  final bool saved;
  final Application? application;

  const Job({
    required this.id,
    required this.title,
    required this.company,
    this.attribution = '',
    this.applyUrl = '',
    this.status = 'ACTIVE',
    this.category,
    this.location,
    this.workMode,
    this.experience,
    this.employment,
    this.currency,
    this.salaryMin,
    this.salaryMax,
    this.postedAt,
    this.discoveredAt,
    this.verifiedAt,
    this.expiresAt,
    this.skills = const [],
    this.saved = false,
    this.application,
  });

  factory Job.fromRow(RowData r) => Job(
    id: r['id'],
    title: r['title'],
    company: r['company'],
    attribution: r['attribution'] ?? '',
    applyUrl: r['apply_url'] ?? '',
    status: r['status'] ?? 'ACTIVE',
    category: r['category'],
    location: r['location'],
    workMode: r['work_mode'],
    experience: r['experience_level'],
    employment: r['employment_type'],
    currency: r['salary_currency'],
    salaryMin: r['salary_min'],
    salaryMax: r['salary_max'],
    postedAt: parseTime(r['posted_at']),
    discoveredAt: parseTime(r['discovered_at']),
    verifiedAt: parseTime(r['last_verified_at']),
    expiresAt: parseTime(r['expires_at']),
    skills: textList(r['skills']),
    saved: r['saved'] == true,
    application: Application.fromRow(r),
  );

  /// Whether a closing date still matters to the user.
  bool get awaitsApplying =>
      application == null || application!.stage == Stage.toApply;

  bool get active => status == 'ACTIVE';

  /// Null while the job is open.
  String? get closedLabel => switch (status) {
    'ACTIVE' => null,
    'UNVERIFIED' => 'not seen recently',
    'POSSIBLY_EXPIRED' => 'may have closed',
    _ => 'closed',
  };

  /// The site to credit. Several searches can share one provider.
  String get provider =>
      attribution.startsWith('Himalayas') ? 'Himalayas' : attribution;

  Job withSaved(bool value) => _copy(value, application);
  Job withApplication(Application? value) => _copy(saved, value);

  Job _copy(bool saved, Application? application) => Job(
    id: id,
    title: title,
    company: company,
    attribution: attribution,
    applyUrl: applyUrl,
    status: status,
    category: category,
    location: location,
    workMode: workMode,
    experience: experience,
    employment: employment,
    currency: currency,
    salaryMin: salaryMin,
    salaryMax: salaryMax,
    postedAt: postedAt,
    discoveredAt: discoveredAt,
    verifiedAt: verifiedAt,
    expiresAt: expiresAt,
    skills: skills,
    saved: saved,
    application: application,
  );
}

/// Everything on the job page. The long text is only fetched here.
class JobDetails {
  final Job job;
  final String description;
  final String? salaryPeriod;
  final int? minimumYears, maximumYears;
  final List<String> matchedOn, sources;

  const JobDetails(
    this.job, {
    this.description = '',
    this.salaryPeriod,
    this.minimumYears,
    this.maximumYears,
    this.matchedOn = const [],
    this.sources = const [],
  });

  JobDetails withJob(Job value) => JobDetails(
    value,
    description: description,
    salaryPeriod: salaryPeriod,
    minimumYears: minimumYears,
    maximumYears: maximumYears,
    matchedOn: matchedOn,
    sources: sources,
  );

  /// Label and value pairs in reading order. Unknown facts are left out,
  /// except salary, where the absence itself is useful.
  List<(String, String)> get facts => [
    if (job.closedLabel != null) ('Status', _sentence(job.closedLabel!)),
    if (job.experience != null) ('Level', job.experience!),
    if (_years != null) ('Experience', _years!),
    if (job.employment != null) ('Type', job.employment!),
    if (_where.isNotEmpty) ('Where', _where),
    ('Salary', _salary),
    if (job.postedAt != null) ('Posted', dateLabel(job.postedAt!)),
    if (job.expiresAt != null) ('Closes', dateLabel(job.expiresAt!)),
    if (job.verifiedAt != null) ('Checked', dateLabel(job.verifiedAt!)),
    if (matchedOn.isNotEmpty) ('Matched on', matchedOn.join(', ')),
  ];

  String get _where =>
      [job.workMode, job.location].whereType<String>().join(', ');

  String? get _years => switch ((minimumYears, maximumYears)) {
    (null, _) => null,
    (final min?, null) => '$min+ years',
    (final min?, final max?) => '$min to $max years',
  };

  String get _salary {
    final amounts = {
      ?job.salaryMin,
      ?job.salaryMax,
    }.map(_thousands).join(' to ');
    if (amounts.isEmpty) return 'Not listed';
    return [
      if (job.currency != null) job.currency!,
      amounts,
      if (salaryPeriod != null) salaryPeriod!.toLowerCase(),
    ].join(' ');
  }
}

String _sentence(String s) => s[0].toUpperCase() + s.substring(1);

String _thousands(num value) => value
    .toStringAsFixed(value == value.roundToDouble() ? 0 : 2)
    .replaceAllMapped(RegExp(r'\d(?=(\d{3})+(?!\d))'), (m) => '${m[0]},');

/// Distinct, non-blank strings from a nullable database array.
List<String> textList(Object? value) => List.unmodifiable({
  for (final item in value as List? ?? const [])
    if (item is String && item.trim().isNotEmpty) item,
});
