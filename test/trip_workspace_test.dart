import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:travel_buddy/features/explore/trip_finder_screen.dart';
import 'package:travel_buddy/features/itinerary/planning/group_snapshot.dart';
import 'package:travel_buddy/features/itinerary/planning/trip_budget_screen.dart';
import 'package:travel_buddy/features/itinerary/planning/trip_exports.dart';
import 'package:travel_buddy/features/itinerary/planning/trip_workspace_screen.dart';
import 'package:travel_buddy/features/trails/trail_track.dart';
import 'package:travel_buddy/models/destination.dart';
import 'package:travel_buddy/models/itinerary.dart';
import 'package:travel_buddy/models/mock_destinations.dart';
import 'package:travel_buddy/models/trip_plan.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final start = DateTime.utc(2027, 7, 10, 10);
  final catalog = {
    for (final destination in MockDestinations.items)
      destination.id: destination,
  };

  testWidgets(
    'trip brief saves meeting and booking details from the workspace',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: TripWorkspaceScreen(tripId: 'sample_trip_1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit trip brief'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'Trailhead at 08:00',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'Lodge 123');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Trailhead at 08:00'), findsOneWidget);
      expect(find.textContaining('Lodge 123'), findsOneWidget);
    },
  );

  Itinerary tripWith(TripPlan plan) => Itinerary(
    id: 'my-trip',
    name: 'Mountain weekend',
    createdAt: start,
    stops: const [ItineraryStop(destinationId: 'dest_01', order: 0)],
    plan: plan,
  );

  test('schedules overlapping stops without marking adjacent stops', () {
    final plan = TripPlan(
      stopPlans: {
        'a': TripStopPlan(start: start, minutes: 60),
        'b': TripStopPlan(
          start: start.add(const Duration(minutes: 30)),
          minutes: 30,
        ),
        'c': TripStopPlan(
          start: start.add(const Duration(hours: 1)),
          minutes: 20,
        ),
      },
    );
    expect(plan.overlappingStops(['a', 'b', 'c']), {'a', 'b'});
  });

  test('splits paise exactly and keeps trip data through serialization', () {
    expect(parseRupees('10.02'), 1002);
    expect(parseRupees('10.001'), isNull);
    const plan = TripPlan(
      people: ['A', 'B', 'C'],
      estimates: {'Food': 2500},
      expenses: [
        TripExpense(
          label: 'Lunch',
          category: 'Food',
          paise: 1001,
          paidBy: 'A',
          splitAmong: ['A', 'B', 'C'],
        ),
      ],
    );
    final loaded = Itinerary.fromJson(tripWith(plan).toJson()).plan;
    expect(loaded.balances, {'A': 667, 'B': -334, 'C': -333});
    expect(loaded.estimates['Food'], 2500);
  });

  test('group files share schedules and votes without personal brief or expense fields', () {
    final trip = tripWith(
      TripPlan(
        notes: 'private note',
        bookingReferences: 'private booking',
        stopPlans: {
          'dest_01': TripStopPlan(start: start, note: 'private stop note'),
        },
        people: const ['A'],
        votes: const {
          'dest_01': {'A'},
        },
        assignments: const {'water': 'A'},
      ),
    );
    final snapshot = jsonEncode(groupSnapshot(trip));
    final imported = readGroupSnapshot(snapshot);
    expect(snapshot, isNot(contains('private')));
    expect(imported.plan.groupId, trip.id);
    expect(imported.plan.stopPlans['dest_01']!.start, start);
    expect(imported.plan.votes['dest_01'], {'A'});
    expect(imported.plan.assignments['water'], 'A');
    expect(() => readGroupSnapshot('{}'), throwsFormatException);
  });

  test('exports usable PDF and calendar event data', () async {
    final trip = tripWith(
      TripPlan(
        stopPlans: {
          'dest_01': TripStopPlan(
            start: start,
            note: 'First, go here\nThen explore; see notes',
          ),
        },
      ),
    );
    final calendar = calendarForTrip(trip, catalog);
    expect(calendar, contains('DTSTART:20270710T100000Z\r\n'));
    expect(
      calendar,
      contains(r'DESCRIPTION:First\, go here\nThen explore\; see notes'),
    );
    expect(
      calendar.split('\r\n').every((line) => utf8.encode(line).length <= 75),
      isTrue,
    );
    final pdf = await pdfForTrip(
      trip,
      catalog,
      (date) => '10 July',
      (date) => '10:00',
    );
    expect(ascii.decode(pdf.take(4).toList()), '%PDF');
  });

  test(
    'recommendations respect seasons, room for the whole trip, and budget',
    () {
      final valley = catalog['dest_01']!;
      List<TripMatch> results(int month, int budget) => recommendTrips(
        destinations: [valley],
        startingPoint: const LatLng(28.61, 77.21),
        dates: DateTimeRange(
          start: DateTime(2027, month, 5),
          end: DateTime(2027, month, 20),
        ),
        maxDifficulty: DifficultyLevel.expert,
        budgetPaise: budget,
      );
      expect(results(7, 1000000).single.destination.id, valley.id);
      expect(results(1, 1000000), isEmpty);
      expect(results(7, 100), isEmpty);
    },
  );

  test('GPX measures individual segments and rejects invalid coordinates', () {
    final track = TrailTrack.parse('''
      <gpx version="1.1" xmlns="http://www.topografix.com/GPX/1/1"><trk>
        <trkseg><trkpt lat="30" lon="78"><ele>100</ele></trkpt><trkpt lat="30.01" lon="78"><ele>140</ele></trkpt></trkseg>
        <trkseg><trkpt lat="31" lon="79"><ele>400</ele></trkpt><trkpt lat="31.01" lon="79"><ele>420</ele></trkpt></trkseg>
      </trk></gpx>
    ''');
    expect(track.segments.length, 2);
    expect(track.distanceKm, closeTo(2.2, .1));
    expect(track.climbMeters, 60);
    expect(
      () =>
          TrailTrack.parse('<gpx><rte><rtept lat="NaN" lon="78"/></rte></gpx>'),
      throwsFormatException,
    );
  });
}
