typedef RowData = Map<String, dynamic>;
const stages = [
  'INTERESTED',
  'SAVED',
  'APPLIED',
  'ASSESSMENT',
  'INTERVIEW',
  'OFFER',
  'REJECTED',
  'WITHDRAWN',
];
const filters = {
  'category': 'Category',
  'company': 'Company',
  'location': 'City or country',
  'work_mode': 'Work mode',
  'experience_level': 'Experience',
  'employment_type': 'Employment type',
  'skills': 'Skill',
  'posted_at': 'Posted since (YYYY-MM-DD)',
  'discovered_at': 'Found since (YYYY-MM-DD)',
  'salary_min': 'Minimum salary',
  'salary_currency': 'Currency',
  'attribution': 'Source',
  'status': 'Status',
};
const sorts = {
  'priority': 'Internships first',
  'discovered_at': 'Recently found',
  'posted_at': 'Recently posted',
  'salary_min': 'Highest salary',
};
const pageSize = 20;

class Search {
  final int tab;
  final String text, sort;
  final Map<String, String> fields;
  const Search(
    this.tab, {
    this.text = '',
    this.sort = 'priority',
    this.fields = const {},
  });
}

abstract interface class Jobs {
  Future<List<RowData>> page(Search search, int start);
  Future<RowData> details(String id);
  Future<void> bookmark(String id, bool save);
  Future<void> track(String id, String stage, String notes, String? applied);
}

Uri? safeLink(String url) {
  final u = Uri.tryParse(url);
  if (u == null ||
      u.scheme != 'https' ||
      u.userInfo.isNotEmpty ||
      u.hasPort ||
      !const {
        'himalayas.app',
        'remoteok.com',
        'www.arbeitnow.com',
      }.contains(u.host) ||
      !url.startsWith('https://${u.host}/') ||
      url.contains('\\') ||
      u.hasFragment) {
    return null;
  }
  return u;
}

String? jobPath(Object? id) =>
    id is String &&
        RegExp(r'^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$').hasMatch(id)
    ? '/job/$id'
    : null;
String stamp(Object? value) =>
    DateTime.tryParse('$value')?.toLocal().toString().substring(0, 16) ??
    'Unknown';

const inboxCategories = {
  '': 'All',
  'MOBILE_DEVELOPMENT': 'Mobile',
  'AI_ML': 'AI/ML',
};

String elapsedLabel(Object? time, DateTime now) {
  final date = DateTime.tryParse('$time');
  if (date == null) return '';
  final age = now.difference(date);
  if (age.inMinutes < 1) return 'now';
  if (age.inHours < 1) return '${age.inMinutes}m';
  if (age.inDays < 1) return '${age.inHours}h';
  return '${age.inDays}d';
}
