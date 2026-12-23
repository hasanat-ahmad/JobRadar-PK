import 'package:material_ui/material_ui.dart';

import '../../../core/widgets.dart';
import '../domain/job_query.dart';

/// Returns the narrowed query, or null if the sheet was dismissed.
Future<JobQuery?> showFilters(BuildContext context, JobQuery query) =>
    showModalBottomSheet<JobQuery>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      useRootNavigator: true,
      constraints: sheetSize(context),
      builder: (_) => FilterSheet(query),
    );

class FilterSheet extends StatefulWidget {
  final JobQuery query;
  const FilterSheet(this.query, {super.key});
  @override
  State<FilterSheet> createState() => _FilterSheet();
}

class _FilterSheet extends State<FilterSheet> {
  final form = GlobalKey<FormState>();
  late JobSort sort = widget.query.sort;
  late final values = {...widget.query.filters};

  void put(JobFilter filter, String? value) {
    if (value == null || value.trim().isEmpty) {
      values.remove(filter);
    } else {
      values[filter] = value.trim();
    }
  }

  void apply() {
    if (!form.currentState!.validate()) return;
    Navigator.pop(
      context,
      widget.query.copyWith(filters: Map.unmodifiable(values), sort: sort),
    );
  }

  String? checkSalary(String? value) {
    final text = value?.trim() ?? '';
    final amount = num.tryParse(text);
    return text.isEmpty || (amount != null && amount >= 0 && amount.isFinite)
        ? null
        : 'Enter a number, for example 50000';
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              gutter(context),
              0,
              gutter(context),
              16,
            ),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Filters',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  ChoiceGroup('Sort by', [
                    for (final s in JobSort.values)
                      ChoiceChip(
                        label: Text(s.label),
                        selected: s == sort,
                        onSelected: (_) => setState(() => sort = s),
                      ),
                  ]),
                  for (final filter in JobFilter.values)
                    if (filter.choices.isNotEmpty)
                      ChoiceGroup(filter.label, [
                        for (final MapEntry(key: label, :value)
                            in filter.choices.entries)
                          ChoiceChip(
                            label: Text(label),
                            selected: values[filter] == value,
                            onSelected: (on) =>
                                setState(() => put(filter, on ? value : null)),
                          ),
                      ])
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: TextFormField(
                          initialValue: values[filter],
                          keyboardType: filter == JobFilter.salary
                              ? TextInputType.number
                              : TextInputType.text,
                          validator: filter == JobFilter.salary
                              ? checkSalary
                              : null,
                          decoration: InputDecoration(labelText: filter.label),
                          onChanged: (v) => put(filter, v),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ),
        const Divider(),
        SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: gutter(context),
              vertical: 12,
            ),
            child: Row(
              spacing: 10,
              children: [
                OutlinedButton(
                  onPressed: () => Navigator.pop(
                    context,
                    widget.query.copyWith(
                      filters: const {},
                      sort: JobSort.found,
                    ),
                  ),
                  child: const Text('Reset'),
                ),
                Expanded(
                  child: FilledButton(
                    onPressed: apply,
                    child: const Text('Show jobs'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
