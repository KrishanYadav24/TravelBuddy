import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../models/destination.dart';
import '../../../models/itinerary.dart';
import '../../../models/trip_plan.dart';
import '../../../services/destination_repository.dart';
import '../packing_checklist.dart';
import '../providers/itinerary_provider.dart';
import 'trip_exports.dart';

class TripWorkspaceScreen extends ConsumerWidget {
  const TripWorkspaceScreen({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref
        .watch(itineraryProvider)
        .where((trip) => trip.id == tripId)
        .firstOrNull;
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Trip workspace')),
        body: const Center(child: Text('Trip unavailable')),
      );
    }
    final destinations = {
      for (final destination
          in ref.watch(allDestinationsProvider).value ?? <Destination>[])
        destination.id: destination,
    };
    final localizations = MaterialLocalizations.of(context);
    final plan = trip.plan;
    final timed = trip.stops.any(
      (stop) =>
          plan.stopPlans[stop.destinationId]?.start != null ||
          stop.plannedDate != null,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Trip workspace')),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text('Export PDF'),
                    onPressed: () => _export(
                      context,
                      () => pdfForTrip(
                        trip,
                        destinations,
                        localizations.formatMediumDate,
                        (time) => localizations.formatTimeOfDay(
                          TimeOfDay.fromDateTime(time),
                        ),
                      ),
                      'trip-brief.pdf',
                      'application/pdf',
                    ),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_month_outlined),
                    label: const Text('Export calendar'),
                    onPressed: timed
                        ? () => _export(
                            context,
                            () async => Uint8List.fromList(
                              utf8.encode(calendarForTrip(trip, destinations)),
                            ),
                            'trip.ics',
                            'text/calendar',
                          )
                        : null,
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.checklist),
                    label: const Text('Packing list'),
                    onPressed: () => context.push(
                      '/itinerary/${Uri.encodeComponent(trip.id)}/packing',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    label: const Text('Trip budget'),
                    onPressed: () => context.push(
                      '/itinerary/${Uri.encodeComponent(trip.id)}/budget',
                    ),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.group_outlined),
                    label: const Text('Travel group'),
                    onPressed: () => context.push(
                      '/itinerary/${Uri.encodeComponent(trip.id)}/group',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Offline trip brief',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${PackingChecklist.items.keys.where(trip.packedItems.contains).length} of ${PackingChecklist.items.length} packing items checked',
                      ),
                      if (plan.meetingPoint.isNotEmpty)
                        SelectableText('Meeting point\n${plan.meetingPoint}'),
                      if (plan.bookingReferences.isNotEmpty)
                        SelectableText(
                          'Booking references\n${plan.bookingReferences}',
                        ),
                      if (plan.notes.isNotEmpty) SelectableText(plan.notes),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Edit trip brief'),
                          onPressed: () => _editBrief(context, ref, trip),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Daily schedule',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (trip.stops.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Add stops to put together a schedule.'),
                ),
              ..._schedule(context, ref, trip, destinations),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _schedule(
    BuildContext context,
    WidgetRef ref,
    Itinerary trip,
    Map<String, Destination> destinations,
  ) {
    final byDay = <DateTime?, List<ItineraryStop>>{};
    final conflicts = trip.plan.overlappingStops(
      trip.stops.map((stop) => stop.destinationId),
    );
    final locale = MaterialLocalizations.of(context);
    for (final stop in trip.stops) {
      final date =
          trip.plan.stopPlans[stop.destinationId]?.start ?? stop.plannedDate;
      (byDay[date == null ? null : DateUtils.dateOnly(date)] ??= []).add(stop);
    }
    final days = byDay.keys.nonNulls.toList()..sort();
    return [
      for (final day in [...days, if (byDay.containsKey(null)) null]) ...[
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(
            day == null ? 'Unscheduled' : locale.formatFullDate(day),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        for (final stop
            in byDay[day]!..sort((a, b) {
              final first = trip.plan.stopPlans[a.destinationId]?.start;
              final second = trip.plan.stopPlans[b.destinationId]?.start;
              if (first == null && second == null) {
                return a.order.compareTo(b.order);
              }
              if (first == null) return 1;
              if (second == null) return -1;
              return first.compareTo(second);
            }))
          ListTile(
            title: Text(
              destinations[stop.destinationId]?.name ?? stop.destinationId,
            ),
            subtitle: Text(
              [
                if (trip.plan.stopPlans[stop.destinationId]?.start
                    case final start?)
                  '${locale.formatTimeOfDay(TimeOfDay.fromDateTime(start))} · ${trip.plan.stopPlans[stop.destinationId]!.minutes} min',
                if (trip.plan.stopPlans[stop.destinationId]?.note
                    case final note? when note.isNotEmpty)
                  note,
                if (conflicts.contains(stop.destinationId))
                  'Overlaps another stop',
              ].join('\n'),
            ),
            trailing: const Icon(Icons.edit_calendar_outlined),
            onTap: () => _editStop(
              context,
              ref,
              trip,
              stop,
              destinations[stop.destinationId]?.name,
            ),
          ),
      ],
    ];
  }

  Future<void> _export(
    BuildContext context,
    Future<Uint8List> Function() build,
    String name,
    String mime,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes = await build();
      if (context.mounted) await shareTripFile(context, name, mime, bytes);
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Could not export the trip file.')),
        );
      }
    }
  }

  Future<void> _editBrief(
    BuildContext context,
    WidgetRef ref,
    Itinerary trip,
  ) async {
    final values = await _editFields(context, 'Edit trip brief', {
      'Meeting point': trip.plan.meetingPoint,
      'Booking references': trip.plan.bookingReferences,
      'Trip notes': trip.plan.notes,
    });
    if (values == null || !context.mounted) return;
    ref
        .read(itineraryProvider.notifier)
        .updatePlan(
          trip.id,
          (plan) => plan.copyWith(
            meetingPoint: values[0],
            bookingReferences: values[1],
            notes: values[2],
          ),
        );
  }

  Future<void> _editStop(
    BuildContext context,
    WidgetRef ref,
    Itinerary trip,
    ItineraryStop stop,
    String? name,
  ) async {
    final previous =
        trip.plan.stopPlans[stop.destinationId] ?? const TripStopPlan();
    final now = DateTime.now();
    final initial = previous.start ?? stop.plannedDate ?? now;
    final result = await showDialog<TripStopPlan>(
      context: context,
      builder: (_) => _StopEditor(
        title: name ?? stop.destinationId,
        initial: initial,
        previous: previous,
      ),
    );
    if (result == null || !context.mounted) return;
    ref
        .read(itineraryProvider.notifier)
        .setStopPlan(trip.id, stop.destinationId, result);
  }
}

Future<List<String>?> _editFields(
  BuildContext context,
  String title,
  Map<String, String> defaults,
) async {
  final rows = defaults.entries.toList();
  final values = rows.map((entry) => entry.value).toList();
  return showDialog<List<String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, row) in rows.indexed)
              TextFormField(
                initialValue: row.value,
                maxLength: 450,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: row.key,
                  counterText: '',
                ),
                onChanged: (value) => values[index] = value.trim(),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, values),
          child: const Text('Save'),
        ),
      ],
    ),
  );
}

class _StopEditor extends StatefulWidget {
  const _StopEditor({
    required this.title,
    required this.initial,
    required this.previous,
  });
  final String title;
  final DateTime initial;
  final TripStopPlan previous;
  @override
  State<_StopEditor> createState() => _StopEditorState();
}

class _StopEditorState extends State<_StopEditor> {
  final form = GlobalKey<FormState>();
  late DateTime? start = widget.previous.start;
  late int minutes = widget.previous.minutes;
  late String note = widget.previous.note;

  @override
  Widget build(BuildContext context) {
    final value = start;
    final locale = MaterialLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(
                  value == null
                      ? 'Set date and time'
                      : '${locale.formatMediumDate(value)} · ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(value))}',
                ),
                onPressed: _pickTime,
              ),
              if (value != null)
                TextButton(
                  onPressed: () => setState(() => start = null),
                  child: const Text('Remove time'),
                ),
              TextFormField(
                initialValue: '$minutes',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Duration in minutes',
                ),
                validator: (input) {
                  final number = int.tryParse(input ?? '');
                  return number != null && number >= 1 && number <= 1440
                      ? null
                      : 'Enter 1–1440 minutes';
                },
                onSaved: (input) => minutes = int.parse(input!),
              ),
              TextFormField(
                initialValue: note,
                maxLength: 450,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Stop notes'),
                onSaved: (input) => note = input?.trim() ?? '',
              ),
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
          onPressed: () {
            if (!form.currentState!.validate()) return;
            form.currentState!.save();
            Navigator.pop(
              context,
              TripStopPlan(start: start, minutes: minutes, note: note),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _pickTime() async {
    final initial = start ?? widget.initial;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(initial.year - 5),
      lastDate: DateTime(initial.year + 10),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(
      () => start = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }
}
