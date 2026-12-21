import 'dart:convert';

import '../../../models/itinerary.dart';
import '../../../models/trip_plan.dart';

Map<String, Object?> groupSnapshot(Itinerary trip) => {
  'format': 'travelbuddy-group-v1',
  'id': trip.plan.groupId ?? trip.id,
  'name': trip.name,
  'stops': trip.stops.map((stop) => stop.toMap()).toList(),
  'people': trip.plan.people,
  'votes': trip.plan.votes.map((id, names) => MapEntry(id, names.toList())),
  'assignments': trip.plan.assignments,
  'times': trip.plan.stopPlans.map(
    (id, plan) => MapEntry(id, {
      'start': plan.start?.toIso8601String(),
      'minutes': plan.minutes,
    }),
  ),
};

Itinerary readGroupSnapshot(String source) {
  final data = jsonDecode(source);
  if (data is! Map<String, dynamic> ||
      data['format'] != 'travelbuddy-group-v1') {
    throw const FormatException('Choose a TravelBuddy group plan.');
  }
  final id = _short(data['id']);
  final name = _short(data['name']);
  final stopData = data['stops'] as List;
  final names = data['people'] as List;
  if (stopData.length > 100 || names.length > 50) {
    throw const FormatException('The group plan is too large.');
  }
  final people = names.map(_short).toSet().toList();
  final stops = <ItineraryStop>[];
  final ids = <String>{};
  for (final stop in stopData) {
    final destinationId = _short(stop['destinationId']);
    if (!ids.add(destinationId)) {
      throw const FormatException('The plan has duplicate stops.');
    }
    final date = stop['plannedDate'] as String?;
    stops.add(
      ItineraryStop(
        destinationId: destinationId,
        order: stops.length,
        plannedDate: date == null ? null : DateTime.parse(date),
      ),
    );
  }
  final trip = TripPlan.fromMap({
    'people': people,
    'stopPlans': data['times'],
    'votes': data['votes'],
    'assignments': data['assignments'],
    'groupId': id,
  });
  return Itinerary(
    id: id,
    name: name,
    stops: stops,
    createdAt: DateTime.now(),
    plan: TripPlan(
      groupId: id,
      people: people,
      votes: {
        for (final vote in trip.votes.entries.where(
          (vote) => ids.contains(vote.key),
        ))
          vote.key: vote.value.intersection(people.toSet()),
      },
      assignments: {
        for (final assignment in trip.assignments.entries.where(
          (entry) => people.contains(entry.value),
        ))
          _short(assignment.key): assignment.value,
      },
      stopPlans: {
        for (final plan in trip.stopPlans.entries.where(
          (entry) => ids.contains(entry.key),
        ))
          plan.key: TripStopPlan(
            start: plan.value.start,
            minutes: plan.value.minutes,
          ),
      },
    ),
  );
}

String _short(Object? value) {
  if (value is! String || value.trim().isEmpty || value.length > 160) {
    throw const FormatException('The group plan contains an invalid entry.');
  }
  return value.trim();
}
