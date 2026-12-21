import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets.dart';
import '../../dashboard/home.dart';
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
  int refresh = 0;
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

  @override
  Widget build(BuildContext context) => BlocBuilder<Feed, FeedState>(
    bloc: feed,
    builder: (context, s) => RefreshIndicator(
      onRefresh: () async {
        setState(() => refresh++);
        await feed.load();
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (widget.tab == 0)
            Summary(widget.store, key: ValueKey(refresh))
          else ...[
            TextField(
              controller: input,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => submit(),
              decoration: InputDecoration(
                hintText: 'Title, company or skill',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: submit,
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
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
            Card(
              child: InkWell(
                onTap: () async {
                  await context.push(jobPath(r['id'])!);
                  if (mounted) feed.load();
                },
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r['company'],
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      Text(
                        r['title'],
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        [
                          r['location'],
                          r['work_mode'],
                          r['experience_level'],
                          r['application_status'],
                          if (r['status'] != 'ACTIVE') r['status'],
                        ].whereType<String>().join(' · '),
                      ),
                      Text('Found ${stamp(r["discovered_at"])}'),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Credit(r),
                          IconButton(
                            tooltip: r['saved']
                                ? 'Remove bookmark'
                                : 'Bookmark',
                            onPressed: () => guard(context, () async {
                              await widget.store.bookmark(r['id'], !r['saved']);
                              if (mounted) await feed.load();
                            }),
                            icon: Icon(
                              r['saved']
                                  ? Icons.bookmark
                                  : Icons.bookmark_outline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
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
    ),
  );
}
