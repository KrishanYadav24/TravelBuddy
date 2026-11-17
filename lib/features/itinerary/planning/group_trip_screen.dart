import 'dart:convert';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../models/itinerary.dart';
import '../../../services/destination_repository.dart';
import '../packing_checklist.dart';
import '../providers/itinerary_provider.dart';
import 'group_snapshot.dart';
import 'trip_exports.dart';

class GroupTripScreen extends ConsumerWidget {
  const GroupTripScreen({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref
        .watch(itineraryProvider)
        .where((item) => item.id == tripId)
        .firstOrNull;
    final catalog = ref.watch(allDestinationsProvider).value ?? [];
    final names = {
      for (final destination in catalog) destination.id: destination.name,
    };
    if (trip == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Travel group')),
        body: const Center(child: Text('Trip unavailable')),
      );
    }
    final plan = trip.plan;
    final notifier = ref.read(itineraryProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Travel group')),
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
              const SizedBox(height: 8),
              const Text(
                'Send a group plan file to invite travelers. Import a returned file to review their updates.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    icon: const Icon(Icons.group_add_outlined),
                    label: const Text('Invite or share update'),
                    onPressed: () async {
                      try {
                        await shareTripFile(
                          context,
                          'travelbuddy-group.json',
                          'application/json',
                          Uint8List.fromList(
                            utf8.encode(jsonEncode(groupSnapshot(trip))),
                          ),
                        );
                      } catch (_) {
                        if (context.mounted) {
                          _notify(context, 'Could not share the group plan.');
                        }
                      }
                    },
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.file_open_outlined),
                    label: const Text('Import group plan'),
                    onPressed: () => importGroupPlan(context, ref, trip),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Travelers',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final person in plan.people) Chip(label: Text(person)),
                  ActionChip(
                    avatar: const Icon(Icons.person_add_alt),
                    label: const Text('Add traveler'),
                    onPressed: plan.people.length >= 50
                        ? null
                        : () async {
                            final added = await _nameDialog(
                              context,
                              plan.people,
                            );
                            if (added != null && context.mounted) {
                              notifier.updatePlan(
                                tripId,
                                (latest) => latest.copyWith(
                                  people: {...latest.people, added}.toList(),
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                'Destination votes',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (trip.stops.isEmpty)
                const Text('Add itinerary stops to start a vote.'),
              if (plan.people.isEmpty)
                const Text(
                  'Add travelers to record votes and assign packing items.',
                ),
              for (final stop in trip.stops)
                ExpansionTile(
                  title: Text(names[stop.destinationId] ?? stop.destinationId),
                  subtitle: Text(
                    '${plan.votes[stop.destinationId]?.length ?? 0} votes',
                  ),
                  children: [
                    for (final person in plan.people)
                      CheckboxListTile(
                        title: Text(person),
                        value:
                            plan.votes[stop.destinationId]?.contains(person) ??
                            false,
                        onChanged: (selected) => notifier.updatePlan(tripId, (
                          latest,
                        ) {
                          final chosen = {...?latest.votes[stop.destinationId]};
                          selected == true
                              ? chosen.add(person)
                              : chosen.remove(person);
                          return latest.copyWith(
                            votes: {
                              ...latest.votes,
                              stop.destinationId: chosen,
                            },
                          );
                        }),
                      ),
                  ],
                ),
              const SizedBox(height: 16),
              Text(
                'Packing assignments',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              for (final item in PackingChecklist.items.entries)
                ListTile(
                  title: Text(item.value),
                  subtitle: Text(plan.assignments[item.key] ?? 'Unassigned'),
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Assign ${item.value}',
                    enabled: plan.people.isNotEmpty,
                    onSelected: (owner) =>
                        notifier.updatePlan(tripId, (latest) {
                          final assignments = {...latest.assignments};
                          if (owner.isEmpty) {
                            assignments.remove(item.key);
                          } else {
                            assignments[item.key] = owner;
                          }
                          return latest.copyWith(assignments: assignments);
                        }),
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: '', child: Text('Unassigned')),
                      for (final name in plan.people)
                        PopupMenuItem(value: name, child: Text(name)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> importGroupPlan(
    BuildContext context,
    WidgetRef ref, [
    Itinerary? current,
  ]) async {
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'TravelBuddy group plan',
            extensions: ['json'],
            uniformTypeIdentifiers: ['public.json'],
            mimeTypes: ['application/json'],
          ),
        ],
      );
      if (file == null || !context.mounted) return;
      if (await file.length() > 250000) {
        throw const FormatException('The file is too large.');
      }
      final imported = readGroupSnapshot(await file.readAsString());
      if (!context.mounted) return;
      final sameGroup =
          current != null &&
          (current.plan.groupId ?? current.id) == imported.plan.groupId;
      final replace = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(imported.name),
          content: Text(
            '${imported.stops.length} stops · ${imported.plan.people.length} travelers'
            '${sameGroup ? '\n\nApplying the update replaces the shared schedule, votes, and assignments.' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Import a copy'),
            ),
            if (sameGroup)
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Apply shared update'),
              ),
          ],
        ),
      );
      if (replace == null || !context.mounted) return;
      final trip = ref
          .read(itineraryProvider.notifier)
          .applyGroupPlan(imported, updateId: replace ? current!.id : null);
      _notify(context, 'Group plan imported.');
      if (!replace) {
        context.push('/itinerary/${Uri.encodeComponent(trip.id)}/group');
      }
    } catch (_) {
      if (context.mounted) {
        _notify(context, 'Could not import the TravelBuddy group plan.');
      }
    }
  }

  static Future<String?> _nameDialog(
    BuildContext context,
    List<String> existing,
  ) {
    final key = GlobalKey<FormState>();
    var name = '';
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add traveler'),
        content: Form(
          key: key,
          child: TextFormField(
            autofocus: true,
            maxLength: 50,
            decoration: const InputDecoration(labelText: 'Name'),
            onChanged: (value) => name = value.trim(),
            validator: (_) => name.isEmpty
                ? 'Enter a name'
                : existing.any(
                    (person) => person.toLowerCase() == name.toLowerCase(),
                  )
                ? 'Name is already used'
                : null,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(context, name);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  static void _notify(BuildContext context, String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
