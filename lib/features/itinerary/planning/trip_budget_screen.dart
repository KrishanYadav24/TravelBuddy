import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../models/trip_plan.dart';
import '../providers/itinerary_provider.dart';

const _categories = [
  'Transport',
  'Lodging',
  'Food',
  'Permits',
  'Guides',
  'Other',
];

String _rupees(int paise) {
  final amount = paise.abs();
  return '${paise < 0 ? '-' : ''}₹${amount ~/ 100}.${(amount % 100).toString().padLeft(2, '0')}';
}

int? parseRupees(String text) {
  final value = text.trim();
  if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  return int.parse(parts.first) * 100 +
      (parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0);
}

class TripBudgetScreen extends ConsumerWidget {
  const TripBudgetScreen({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref
        .watch(itineraryProvider)
        .where((item) => item.id == tripId)
        .firstOrNull;
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip budget')),
        body: const Center(child: Text('Trip unavailable')),
      );
    }
    final plan = trip.plan;
    final expected = plan.estimates.values.fold(0, (sum, value) => sum + value);
    final spent = plan.expenses.fold(0, (sum, expense) => sum + expense.paise);
    final notifier = ref.read(itineraryProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Trip budget')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                trip.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Wrap(
                    spacing: 20,
                    runSpacing: 8,
                    children: [
                      Text('Estimated ${_rupees(expected)}'),
                      Text('Spent ${_rupees(spent)}'),
                      Text('Remaining ${_rupees(expected - spent)}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Estimates by category',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              for (final category in _categories)
                ListTile(
                  title: Text(category),
                  subtitle: Text(_rupees(plan.estimates[category] ?? 0)),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () async {
                    final value = await _estimate(
                      context,
                      category,
                      plan.estimates[category] ?? 0,
                    );
                    if (value == null || !context.mounted) return;
                    notifier.updatePlan(
                      tripId,
                      (current) => current.copyWith(
                        estimates: {...current.estimates, category: value},
                      ),
                    );
                  },
                ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Expenses',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.add),
                    label: const Text('Add expense'),
                    onPressed: () => _saveExpense(context, ref, plan),
                  ),
                ],
              ),
              if (plan.expenses.isEmpty) const Text('No expenses recorded.'),
              for (final (index, expense) in plan.expenses.indexed)
                ListTile(
                  title: Text(expense.label),
                  subtitle: Text(
                    '${expense.category} · ${_rupees(expense.paise)}'
                    '${expense.paidBy == null ? '' : ' · Paid by ${expense.paidBy}'}'
                    '${expense.splitAmong.isEmpty ? '' : '\nSplit among ${expense.splitAmong.join(', ')}'}',
                  ),
                  onTap: () => _saveExpense(context, ref, plan, index),
                  trailing: IconButton(
                    tooltip: 'Remove ${expense.label}',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => notifier.updatePlan(
                      tripId,
                      (current) => current.copyWith(
                        expenses: current.expenses
                            .where((item) => !identical(item, expense))
                            .toList(),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 18),
              Text(
                'Group balances',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (plan.people.isEmpty)
                const Text('Add travelers in Travel group to split expenses.'),
              for (final row in plan.balances.entries)
                ListTile(
                  title: Text(row.key),
                  subtitle: Text(
                    row.value == 0
                        ? 'Settled'
                        : row.value > 0
                        ? 'Gets back ${_rupees(row.value)}'
                        : 'Owes ${_rupees(-row.value)}',
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveExpense(
    BuildContext context,
    WidgetRef ref,
    TripPlan plan, [
    int? index,
  ]) async {
    final previous = index == null ? null : plan.expenses[index];
    final expense = await showDialog<TripExpense>(
      context: context,
      builder: (_) => _ExpenseEditor(people: plan.people, previous: previous),
    );
    if (expense == null || !context.mounted) return;
    ref.read(itineraryProvider.notifier).updatePlan(tripId, (current) {
      final expenses = [...current.expenses];
      if (previous == null) {
        expenses.add(expense);
      } else {
        final currentIndex = expenses.indexOf(previous);
        if (currentIndex != -1) expenses[currentIndex] = expense;
      }
      return current.copyWith(expenses: expenses);
    });
  }

  Future<int?> _estimate(BuildContext context, String category, int previous) {
    final form = GlobalKey<FormState>();
    var amount = (previous / 100).toStringAsFixed(2);
    return showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$category estimate'),
        content: Form(
          key: form,
          child: TextFormField(
            initialValue: amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(labelText: 'Amount in INR'),
            validator: (input) => parseRupees(input ?? '') == null
                ? 'Enter a valid amount'
                : null,
            onChanged: (value) => amount = value,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                Navigator.pop(context, parseRupees(amount));
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _ExpenseEditor extends StatefulWidget {
  const _ExpenseEditor({required this.people, this.previous});
  final List<String> people;
  final TripExpense? previous;
  @override
  State<_ExpenseEditor> createState() => _ExpenseEditorState();
}

class _ExpenseEditorState extends State<_ExpenseEditor> {
  final form = GlobalKey<FormState>();
  late String category = widget.previous?.category ?? _categories.first;
  late String label = widget.previous?.label ?? '';
  late String price = widget.previous == null
      ? ''
      : (widget.previous!.paise / 100).toStringAsFixed(2);
  late String? payer = widget.previous?.paidBy;
  late Set<String> split = {...?widget.previous?.splitAmong};

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.previous == null ? 'Add expense' : 'Edit expense'),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              initialValue: label,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Expense'),
              validator: (value) => (value?.trim().isEmpty ?? true)
                  ? 'Enter an expense name'
                  : null,
              onChanged: (value) => label = value.trim(),
            ),
            TextFormField(
              initialValue: price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Amount in INR'),
              validator: (value) => (parseRupees(value ?? '') ?? 0) <= 0
                  ? 'Enter an amount above zero'
                  : null,
              onChanged: (value) => price = value,
            ),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final entry in _categories)
                  DropdownMenuItem(value: entry, child: Text(entry)),
              ],
              onChanged: (value) => setState(() => category = value!),
            ),
            if (widget.people.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: payer ?? '',
                decoration: const InputDecoration(labelText: 'Paid by'),
                items: [
                  const DropdownMenuItem(
                    value: '',
                    child: Text('Personal expense'),
                  ),
                  for (final person in widget.people)
                    DropdownMenuItem(value: person, child: Text(person)),
                ],
                onChanged: (value) => setState(() {
                  payer = value!.isEmpty ? null : value;
                  if (payer != null && split.isEmpty) {
                    split.addAll(widget.people);
                  }
                }),
              ),
              if (payer != null) ...[
                const SizedBox(height: 8),
                const Text('Split equally among'),
                for (final person in widget.people)
                  CheckboxListTile(
                    title: Text(person),
                    value: split.contains(person),
                    onChanged: (selected) => setState(() {
                      selected == true
                          ? split.add(person)
                          : split.remove(person);
                    }),
                  ),
                if (split.isEmpty) const Text('Choose at least one traveler.'),
              ],
            ],
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: payer != null && split.isEmpty
            ? null
            : () {
                if (!form.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  TripExpense(
                    label: label,
                    category: category,
                    paise: parseRupees(price)!,
                    paidBy: payer,
                    splitAmong: payer == null ? [] : split.toList(),
                  ),
                );
              },
        child: const Text('Save'),
      ),
    ],
  );
}
