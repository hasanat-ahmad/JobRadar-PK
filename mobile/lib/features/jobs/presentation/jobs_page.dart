import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/services.dart';
import '../../../core/links.dart';
import '../../../core/widgets.dart';
import '../../sources/source_health.dart';
import '../domain/job_query.dart';
import 'filter_sheet.dart';
import 'job_row.dart';
import 'jobs_cubit.dart';

/// The Jobs, Saved and Applied tabs.
class JobsPage extends StatefulWidget {
  final Services services;
  final JobList list;
  const JobsPage(this.services, this.list, {super.key});
  @override
  State<JobsPage> createState() => _JobsPage();
}

class _JobsPage extends State<JobsPage> {
  late final jobs = widget.services.jobs;
  late final cubit = JobsCubit(jobs, JobQuery(widget.list))
    ..search(JobQuery(widget.list));
  final input = TextEditingController();
  Overview? overview;
  bool searching = false;

  @override
  void initState() {
    super.initState();
    loadOverview();
  }

  @override
  void dispose() {
    cubit.close();
    input.dispose();
    super.dispose();
  }

  Future<void> loadOverview() async {
    if (widget.list != JobList.all) return;
    try {
      final value = await widget.services.sources.overview();
      if (mounted) setState(() => overview = value);
    } catch (_) {
      // Counts are extra. The list shows its own error.
    }
  }

  Future<void> refresh() async {
    final (_, ok) = await (loadOverview(), cubit.refresh()).wait;
    if (!ok && mounted) message(context, 'Could not refresh. Try again.');
  }

  void search(String text) =>
      cubit.search(cubit.state.query.copyWith(text: text.trim()));

  void toggleSearch() {
    setState(() => searching = !searching);
    if (searching) return;
    input.clear();
    if (cubit.state.query.text.isNotEmpty) search('');
  }

  Future<void> filter() async {
    final next = await showFilters(context, cubit.state.query);
    if (next != null && mounted) await cubit.search(next);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<JobsCubit, JobsState>(
    bloc: cubit,
    builder: (context, state) => RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(gutter(context), 20, gutter(context), 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          header(state.query),
          if (searching) searchField(),
          tabs(state.query),
          if (state.query.filters.isNotEmpty) clearFilters(state.query),
          if ((overview?.needAttention ?? 0) > 0) staleNotice(),
          Divider(color: Theme.of(context).colorScheme.onSurface),
          for (final job in state.jobs)
            JobRow(
              job,
              key: ValueKey(job.id),
              onOpen: () => context.push(jobPath(job.id)!),
              onSave: () =>
                  guard(context, () => jobs.setSaved(job.id, !job.saved)),
            ),
          footer(state),
        ],
      ),
    ),
  );

  Widget header(JobQuery query) => Row(
    children: [
      Expanded(
        child: Semantics(
          header: true,
          child: Text(switch (widget.list) {
            JobList.all => 'Jobs',
            JobList.saved => 'Saved',
            JobList.applied => 'Applied',
          }, style: Theme.of(context).textTheme.headlineLarge),
        ),
      ),
      IconButton(
        tooltip: searching ? 'Close search' : 'Search',
        onPressed: toggleSearch,
        icon: Icon(searching ? Icons.close : Icons.search),
      ),
      IconButton(
        tooltip: query.filters.isEmpty
            ? 'Filters'
            : 'Filters, ${query.filters.length} on',
        onPressed: filter,
        icon: Badge(
          isLabelVisible: query.filters.isNotEmpty,
          backgroundColor: Theme.of(context).colorScheme.primary,
          textColor: Theme.of(context).colorScheme.onPrimary,
          label: Text('${query.filters.length}'),
          child: const Icon(Icons.tune),
        ),
      ),
    ],
  );

  Widget searchField() => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: TextField(
      controller: input,
      autofocus: true,
      textInputAction: TextInputAction.search,
      onSubmitted: search,
      decoration: const InputDecoration(hintText: 'Title, company or skill'),
    ),
  );

  Widget tabs(JobQuery query) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: widget.list == JobList.applied
        ? TextTabs(
            tabs: {for (final g in StageGroup.values) g: g.label},
            selected: query.stages,
            onSelect: (g) => cubit.search(query.copyWith(stages: g)),
          )
        : TextTabs(
            tabs: {
              for (final c in Category.values)
                c: [c.label, ?count(c)].join(' '),
            },
            selected: query.category,
            onSelect: (c) => cubit.search(query.copyWith(category: c)),
          ),
  );

  int? count(Category category) => switch (category) {
    Category.all => overview?.active,
    Category.mobile => overview?.mobile,
    Category.ai => overview?.ai,
  };

  Widget clearFilters(JobQuery query) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => cubit.search(query.copyWith(filters: const {})),
      child: Text(
        query.filters.length == 1
            ? 'Clear 1 filter'
            : 'Clear ${query.filters.length} filters',
      ),
    ),
  );

  Widget staleNotice() => Align(
    alignment: Alignment.centerLeft,
    child: TextButton(
      style: TextButton.styleFrom(
        padding: EdgeInsets.zero,
        foregroundColor: Theme.of(context).colorScheme.error,
      ),
      onPressed: () => context.push('/sources'),
      child: Text(
        overview!.needAttention == 1
            ? '1 source is behind. Some jobs may be missing.'
            : '${overview!.needAttention} sources are behind. Some jobs may be missing.',
      ),
    ),
  );

  Widget footer(JobsState state) {
    if (state.loading) {
      return Column(
        children: [
          for (var i = 0; i < (state.jobs.isEmpty ? 6 : 1); i++)
            const JobRowPlaceholder(),
        ],
      );
    }
    if (state.failed) return Retry(cubit.retry);
    if (state.jobs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Text(emptyText(state.query)),
      );
    }
    if (!state.more) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: OutlinedButton(
        onPressed: cubit.loadMore,
        child: const Text('Show more'),
      ),
    );
  }

  String emptyText(JobQuery query) {
    if (query.narrowed) return 'Nothing matches. Try fewer filters.';
    return switch (widget.list) {
      JobList.all => 'No jobs yet. New ones appear after the next sync.',
      JobList.saved => 'Tap the bookmark on a job to keep it here.',
      JobList.applied =>
        query.stages == StageGroup.all
            ? 'Open a job and tap Track to follow your application here.'
            : 'No applications at this stage.',
    };
  }
}
