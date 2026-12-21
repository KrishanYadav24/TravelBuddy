import 'dart:convert';

import 'trip_plan.dart';

class ItineraryStop {
  final String destinationId;
  final int order;
  final DateTime? plannedDate;

  const ItineraryStop({
    required this.destinationId,
    required this.order,
    this.plannedDate,
  });

  ItineraryStop copyWith({
    String? destinationId,
    int? order,
    DateTime? plannedDate,
  }) {
    return ItineraryStop(
      destinationId: destinationId ?? this.destinationId,
      order: order ?? this.order,
      plannedDate: plannedDate ?? this.plannedDate,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'destinationId': destinationId,
      'order': order,
      'plannedDate': plannedDate?.toIso8601String(),
    };
  }

  factory ItineraryStop.fromMap(Map<String, dynamic> map) {
    return ItineraryStop(
      destinationId: map['destinationId'] ?? '',
      order: map['order'] ?? 0,
      plannedDate: map['plannedDate'] != null ? DateTime.parse(map['plannedDate']) : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory ItineraryStop.fromJson(String source) => ItineraryStop.fromMap(json.decode(source));
}

class Itinerary {
  final String id;
  final String name;
  final List<ItineraryStop> stops;
  final DateTime createdAt;
  final Set<String> packedItems;
  final TripPlan plan;

  const Itinerary({
    required this.id,
    required this.name,
    required this.stops,
    required this.createdAt,
    this.packedItems = const {},
    this.plan = const TripPlan(),
  });

  Itinerary copyWith({
    String? id,
    String? name,
    List<ItineraryStop>? stops,
    DateTime? createdAt,
    Set<String>? packedItems,
    TripPlan? plan,
  }) {
    return Itinerary(
      id: id ?? this.id,
      name: name ?? this.name,
      stops: stops ?? this.stops,
      createdAt: createdAt ?? this.createdAt,
      packedItems: packedItems ?? this.packedItems,
      plan: plan ?? this.plan,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'stops': stops.map((s) => s.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'packedItems': packedItems.toList(),
      'plan': plan.toMap(),
    };
  }

  factory Itinerary.fromMap(Map<String, dynamic> map) {
    return Itinerary(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Untitled Trip',
      stops: (map['stops'] as List<dynamic>?)
              ?.map((s) => ItineraryStop.fromMap(Map<String, dynamic>.from(s)))
              .toList() ??
          [],
      createdAt: map['createdAt'] != null ? DateTime.parse(map['createdAt']) : DateTime.now(),
      packedItems: (map['packedItems'] as List<dynamic>?)?.whereType<String>().toSet() ?? {},
      plan: TripPlan.fromMap(map['plan'] as Map<String, dynamic>? ?? {}),
    );
  }

  String toJson() => json.encode(toMap());

  factory Itinerary.fromJson(String source) => Itinerary.fromMap(json.decode(source));
}
