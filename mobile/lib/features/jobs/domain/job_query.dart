import 'application.dart';
import 'job.dart';

enum JobList { all, saved, applied }

enum Category {
  all('All', null),
  mobile('Mobile', 'MOBILE_DEVELOPMENT'),
  ai('AI/ML', 'AI_ML');

  const Category(this.label, this.code);
  final String label;
  final String? code;
}

/// Tabs on the Applied screen. No stages means every application.
enum StageGroup {
  all('All', []),
  toApply('To apply', [Stage.toApply]),
  applied('Applied', [Stage.applied]),
  test('Test', [Stage.test]),
  interview('Interview', [Stage.interview]),
  offer('Offer', [Stage.offer]),
  closed('Closed', [Stage.rejected, Stage.withdrawn]);

  const StageGroup(this.label, this.stages);
  final String label;
  final List<Stage> stages;
}

enum JobSort {
  found('Newest', 'discovered_at'),
  junior('Internships first', 'priority'),
  posted('Recently posted', 'posted_at'),
  salary('Highest salary', 'salary_min'),
  closing('Closing soon', 'expires_at');

  const JobSort(this.label, this.column);
  final String label, column;

  bool get ascending => this == junior || this == closing;
}

/// Filters with a fixed set of answers map label to stored value; the rest
/// are typed. Date filters hold a number of days.
enum JobFilter {
  experience('Level', 'experience_level', {
    'Internship': 'Internship',
    'Junior': 'Junior',
    'Mid': 'Mid',
    'Senior': 'Senior',
  }),
  workMode('Where', 'work_mode', {
    'Remote': 'Remote',
    'Hybrid': 'Hybrid',
    'On site': 'Onsite',
  }),
  employment('Type', 'employment_type', {
    'Full time': 'Full',
    'Part time': 'Part',
    'Contract': 'Contract',
    'Internship': 'Intern',
  }),
  // Values follow the spelling in config/keywords.yaml.
  skill('Skill', 'skills', {
    'Flutter': 'Flutter',
    'Dart': 'Dart',
    'Kotlin': 'Kotlin',
    'Swift': 'Swift',
    'React Native': 'React Native',
    'Firebase': 'Firebase',
    'Python': 'Python',
    'PyTorch': 'PyTorch',
    'TensorFlow': 'TensorFlow',
    'LLM': 'LLM',
    'NLP': 'NLP',
    'Computer vision': 'computer vision',
    'MLOps': 'MLOps',
    'SQL': 'SQL',
  }),
  found('Found', 'discovered_at', _recent),
  posted('Posted', 'posted_at', _recent),
  status('Status', 'status', {
    'Not seen recently': 'UNVERIFIED',
    'May have closed': 'POSSIBLY_EXPIRED',
    'Closed': 'EXPIRED',
  }),
  company('Company', 'company', {}),
  location('City or country', 'location', {}),
  source('Source', 'attribution', {}),
  salary('Minimum salary', 'salary_min', {}),
  currency('Currency, for example USD', 'salary_currency', {});

  const JobFilter(this.label, this.column, this.choices);
  final String label, column;
  final Map<String, String> choices;
}

const _recent = {'Today': '1', 'This week': '7', 'This month': '30'};

class JobQuery {
  final JobList list;
  final String text;
  final Category category;
  final StageGroup stages;
  final Map<JobFilter, String> filters;
  final JobSort sort;

  const JobQuery(
    this.list, {
    this.text = '',
    this.category = Category.all,
    this.stages = StageGroup.all,
    this.filters = const {},
    this.sort = JobSort.found,
  });

  JobQuery copyWith({
    String? text,
    Category? category,
    StageGroup? stages,
    Map<JobFilter, String>? filters,
    JobSort? sort,
  }) => JobQuery(
    list,
    text: text ?? this.text,
    category: category ?? this.category,
    stages: stages ?? this.stages,
    filters: filters ?? this.filters,
    sort: sort ?? this.sort,
  );

  bool get narrowed => text.isNotEmpty || filters.isNotEmpty;

  /// Whether a job still belongs in this list after the user changes it.
  bool keeps(Job job) => switch (list) {
    JobList.all => true,
    JobList.saved => job.saved,
    JobList.applied =>
      job.application != null &&
          (stages.stages.isEmpty ||
              stages.stages.contains(job.application!.stage)),
  };
}
