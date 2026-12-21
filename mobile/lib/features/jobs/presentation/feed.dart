import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/jobs.dart';

enum Failure { network, invalid }

class FeedState {
  final List<RowData> rows;
  final bool loading, more;
  final Failure? failure;
  const FeedState(
    this.rows, {
    this.loading = false,
    this.more = false,
    this.failure,
  });
}

class Feed extends Cubit<FeedState> {
  final Jobs jobs;
  Search search;
  Feed(this.jobs, this.search) : super(const FeedState([]));
  int revision = 0;
  Future<void> load({Search? next, bool append = false}) async {
    if (append && (state.loading || !state.more)) return;
    if (next != null) search = next;
    final version = ++revision;
    final old = append ? state.rows : <RowData>[];
    emit(FeedState(old, loading: true));
    try {
      final data = await jobs.page(search, old.length);
      if (!isClosed && version == revision) {
        emit(
          FeedState(
            List.unmodifiable([...old, ...data]),
            more: data.length == pageSize,
          ),
        );
      }
    } catch (e) {
      if (!isClosed && version == revision) {
        emit(
          FeedState(
            old,
            more: append,
            failure: e is FormatException ? Failure.invalid : Failure.network,
          ),
        );
      }
    }
  }
}
