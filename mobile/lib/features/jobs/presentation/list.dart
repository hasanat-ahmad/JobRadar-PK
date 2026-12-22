import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets.dart';
import '../../dashboard/inbox.dart';
import '../domain/jobs.dart';
import '../data/store.dart';
import 'feed.dart';

class Listings extends StatefulWidget {
  final Store store;
  final int tab;
  const Listings(this.store, this.tab, {super.key});
  @override
  State<Listings> createState() => _Listings();
}

class _Listings extends State<Listings> {
  late final feed = Feed(
    widget.store,
    Search(widget.tab, sort: widget.tab == 0 ? 'discovered_at' : 'priority'),
  )..load();
  final input = TextEditingController();
  late Future<RowData> overview = widget.store.overview();
  @override
  void dispose() {
    feed.close();
    input.dispose();
    super.dispose();
  }

  void submit({Map<String, String>? fields, String? sort}) => feed.load(
    next: Search(
      widget.tab,
      text: input.text.trim(),
      fields: fields ?? feed.search.fields,
      sort: sort ?? feed.search.sort,
    ),
  );
  Future<void> refine() async {
    final values = {...feed.search.fields};
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter jobs'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in filters.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: TextFormField(
                    initialValue: values[f.key],
                    decoration: InputDecoration(labelText: f.value),
                    onChanged: (v) {
                      if (v.trim().isEmpty) {
                        values.remove(f.key);
                      } else {
                        values[f.key] = v.trim();
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Clear'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Show jobs'),
          ),
        ],
      ),
    );
    if (mounted && ok != null) submit(fields: ok ? values : {});
  }

  void choose(String category) {
    final fields = {...feed.search.fields}..remove('category');
    if (category.isNotEmpty) fields['category'] = category;
    submit(fields: fields);
  }

  Widget searchBox(bool home) => TextField(
    controller: input,
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => submit(),
    decoration: InputDecoration(
      hintText: 'Search jobs or companies',
      prefixIcon: IconButton(
        tooltip: 'Search',
        onPressed: submit,
        icon: const Icon(Icons.search_outlined),
      ),
      suffixIcon: home
          ? IconButton(
              tooltip: 'Filter jobs',
              onPressed: refine,
              icon: const Icon(Icons.tune),
            )
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) => BlocBuilder<Feed, FeedState>(
    bloc: feed,
    builder: (context, s) {
      final home = widget.tab == 0;
      final category = feed.search.fields['category'] ?? '';
      final extra =
          feed.search.fields.length -
          (category.isNotEmpty && inboxCategories.containsKey(category)
              ? 1
              : 0);
      return RefreshIndicator(
        onRefresh: () async {
          if (home) setState(() => overview = widget.store.overview());
          await feed.load();
        },
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width < 380 ? 16 : 26,
            vertical: 10,
          ),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            if (home) ...[
              InboxHeader(overview, searchBox(true), category, choose),
              if (extra > 0 || feed.search.text.isNotEmpty)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () {
                      input.clear();
                      submit(fields: {});
                    },
                    icon: const Icon(Icons.close),
                    label: const Text('Clear search and filters'),
                  ),
                ),
            ] else ...[
              searchBox(false),
              Wrap(
                spacing: 12,
                children: [
                  TextButton.icon(
                    onPressed: refine,
                    icon: const Icon(Icons.tune),
                    label: Text('Filters (${feed.search.fields.length})'),
                  ),
                  DropdownButton<String>(
                    value: feed.search.sort,
                    items: [
                      for (final e in sorts.entries)
                        DropdownMenuItem(value: e.key, child: Text(e.value)),
                    ],
                    onChanged: (v) => submit(sort: v),
                  ),
                ],
              ),
            ],

            for (final r in s.rows)
              JobRow(
                r,
                onOpen: () async {
                  await context.push(jobPath(r['id'])!);
                  if (mounted) feed.load();
                },
                onSave: () => guard(context, () async {
                  await widget.store.bookmark(r['id'], !r['saved']);
                  if (mounted) await feed.load();
                }),
              ),
            if (s.loading) ...[
              const LinearProgressIndicator(),
              for (int n = 0; n < 3; n++)
                const Card(child: SizedBox(height: 118)),
            ] else if (s.failure != null)
              TextButton(
                onPressed: () => feed.load(append: s.more),
                child: Text(
                  s.failure == Failure.invalid
                      ? 'Check dates and salary'
                      : 'Could not load · Retry',
                ),
              )
            else if (s.rows.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Text('No matching jobs yet.'),
              )
            else if (s.more)
              OutlinedButton(
                onPressed: () => feed.load(append: true),
                child: const Text('Show more'),
              ),
          ],
        ),
      );
    },
  );
}

class JobRow extends StatelessWidget {
  final RowData job;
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
    final time = elapsedLabel(job['discovered_at'], DateTime.now());
    final saved = job['saved'] == true;
    final meta = [
      job['company'],
      job['work_mode'] ?? job['location'],
      job['application_status'],
      if (job['status'] != 'ACTIVE') job['status'],
    ].whereType<String>().join(' · ');
    return Column(
      children: [
        InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(job['title'], style: theme.textTheme.titleMedium),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        children: [
                          Text(meta),
                          TextButton(
                            onPressed: () => guard(
                              context,
                              () => openLink(job['apply_url']),
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(48, 48),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              foregroundColor:
                                  theme.colorScheme.onSurfaceVariant,
                              textStyle: const TextStyle(
                                fontSize: 13,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                            child: Text(job['attribution']),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (time.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 6, top: 3),
                    child: Tooltip(
                      message: stamp(job['discovered_at']),
                      child: Text(time, style: theme.textTheme.bodySmall),
                    ),
                  ),
                IconButton(
                  tooltip: saved ? 'Remove bookmark' : 'Bookmark',
                  onPressed: onSave,
                  color: saved
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface,
                  icon: Icon(
                    saved ? Icons.bookmark : Icons.bookmark_outline,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Divider(),
      ],
    );
  }
}
