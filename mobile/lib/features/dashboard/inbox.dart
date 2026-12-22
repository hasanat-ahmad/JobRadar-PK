import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../jobs/domain/jobs.dart';

class InboxHeader extends StatelessWidget {
  final Future<RowData> overview;
  final Widget search;
  final String category;
  final ValueChanged<String> select;
  const InboxHeader(
    this.overview,
    this.search,
    this.category,
    this.select, {
    super.key,
  });

  void summary(BuildContext context, RowData data) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Overview', style: Theme.of(sheet).textTheme.titleLarge),
              for (final item in const {
                'active': 'Active jobs',
                'today': 'Found today',
                'mobile': 'Mobile',
                'ai': 'AI/ML',
                'internships': 'Internships',
                'remote': 'Remote',
              }.entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.value),
                  trailing: Text('${data[item.key] ?? '—'}'),
                ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Source health'),
                subtitle: Text(
                  '${data["monitored"]} monitored · ${data["attention"]} need attention\nLast success ${stamp(data["sync"])}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.pop(sheet);
                  context.push('/sources');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<RowData>(
    future: overview,
    builder: (context, s) {
      final theme = Theme.of(context);
      final data = s.data ?? {};
      final age = elapsedLabel(data['sync'], DateTime.now());
      final issue = (data['attention'] ?? 0) > 0;
      final counts = {
        '': data['active'],
        'MOBILE_DEVELOPMENT': data['mobile'],
        'AI_ML': data['ai'],
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Brand(),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: issue
                        ? theme.colorScheme.error
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  onPressed: () => s.hasData
                      ? summary(context, data)
                      : context.push('/sources'),
                  child: Text(
                    issue
                        ? 'Check sources'
                        : age.isEmpty
                        ? 'Sources'
                        : age == 'now'
                        ? 'Synced now'
                        : 'Synced $age ago',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text('Jobs', style: theme.textTheme.headlineLarge),
          const SizedBox(height: 20),
          search,
          const SizedBox(height: 12),
          Wrap(
            spacing: 22,
            children: [
              for (final item in inboxCategories.entries)
                Semantics(
                  selected: category == item.key,
                  button: true,
                  child: InkWell(
                    onTap: () => select(item.key),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),

                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            width: 2,
                            color: category == item.key
                                ? theme.colorScheme.primary
                                : Colors.transparent,
                          ),
                        ),
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          [
                            item.value,
                            if (counts[item.key] != null) counts[item.key],
                          ].join(' '),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: category == item.key
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: category == item.key
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const Divider(),
        ],
      );
    },
  );
}
