import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'links.dart';

/// Left and right page margin.
double gutter(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 380 ? 18 : 24;

/// Leaves a strip of the page visible, so tapping outside closes the sheet.
BoxConstraints sheetSize(BuildContext context) => BoxConstraints(
  maxWidth: 640,
  maxHeight: MediaQuery.sizeOf(context).height * .88,
);

void message(BuildContext context, String text) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

/// Runs a user action and reports any failure in plain words.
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

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Link text with its underline clear of the letters. Colour and size come
/// from the surrounding button.
class LinkText extends StatelessWidget {
  final String text;
  const LinkText(this.text, {super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(
        bottom: BorderSide(color: DefaultTextStyle.of(context).style.color!),
      ),
    ),
    child: Text(text),
  );
}

/// A row of text tabs. The selected one is bold and underlined.
class TextTabs<T> extends StatelessWidget {
  final Map<T, String> tabs;
  final T selected;
  final ValueChanged<T> onSelect;
  const TextTabs({
    required this.tabs,
    required this.selected,
    required this.onSelect,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 22,
        children: [
          for (final MapEntry(key: tab, value: label) in tabs.entries)
            Semantics(
              button: true,
              selected: tab == selected,
              child: InkWell(
                onTap: () => onSelect(tab),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  child: Container(
                    padding: const EdgeInsets.only(bottom: 3),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: tab == selected
                              ? colors.primary
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: tab == selected
                            ? FontWeight.w700
                            : FontWeight.w400,
                        color: tab == selected
                            ? colors.onSurface
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A titled group of choices.
class ChoiceGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const ChoiceGroup(this.title, this.children, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Wrap(spacing: 8, children: children),
      ],
    ),
  );
}

/// Loads once, then shows the result or a retry button.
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
      if (s.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (s.hasError) {
        return Retry(() => setState(() => future = widget.read()));
      }
      return widget.render(s.requireData);
    },
  );
}

class Retry extends StatelessWidget {
  final VoidCallback onRetry;
  const Retry(this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          const Text('Could not load. Check your connection.'),
          OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
