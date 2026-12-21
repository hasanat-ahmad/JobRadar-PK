import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/jobs/domain/jobs.dart';

void message(BuildContext context, String text) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

Future<void> guard(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (_) {
    if (context.mounted) {
      message(
        context,
        'Could not complete this action. Check your connection and try again.',
      );
    }
  }
}

Future<void> openLink(String value) async {
  final url = safeLink(value);
  if (url == null ||
      !await launchUrl(url, mode: LaunchMode.externalApplication)) {
    throw const FormatException();
  }
}

class Credit extends StatelessWidget {
  final RowData job;
  const Credit(this.job, {super.key});
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => guard(context, () => openLink(job['apply_url'])),
    icon: const Icon(Icons.open_in_new, size: 16),
    label: Text(job['attribution']),
  );
}

class Fetch<T> extends StatefulWidget {
  final Future<T> Function() read;
  final Widget Function(T) render;
  const Fetch(this.read, this.render, {super.key});
  @override
  State<Fetch<T>> createState() => _Fetch<T>();
}

class _Fetch<T> extends State<Fetch<T>> {
  late Future<T> future = widget.read();
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, s) {
      if (s.hasError) {
        return Center(
          child: TextButton(
            onPressed: () => setState(() => future = widget.read()),
            child: const Text('Unavailable · Retry'),
          ),
        );
      }
      if (!s.hasData) return const Center(child: LinearProgressIndicator());
      return widget.render(s.requireData);
    },
  );
}
