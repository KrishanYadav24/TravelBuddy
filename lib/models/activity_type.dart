import 'package:flutter/material.dart';

/// Data model representing a trip activity category and its sub-types.
class ActivityType {
  final String id;
  final String label;
  final IconData iconData;
  final String sceneryAsset;
  final String shortLabel;
  final List<String> subTypes;

  const ActivityType({
    required this.id,
    required this.label,
    required this.iconData,
    required this.sceneryAsset,
    required this.shortLabel,
    required this.subTypes,
  });

  /// Static collection of the 5 top-level India trip activity categories.
  static const List<ActivityType> staticActivities = [
    ActivityType(
      id: 'trekking',
      label: 'Trekking & Hiking',
      iconData: Icons.hiking,
      sceneryAsset: 'assets/scenery/trekking.jpg',
      shortLabel: 'Mountains',
      subTypes: ['Day hike', 'Multi-day trek', 'Himalayan trek'],
    ),
    ActivityType(
      id: 'wildlife',
      label: 'Wildlife & Safari Expeditions',
      iconData: Icons.pets,
      sceneryAsset: 'assets/scenery/wildlife.jpg',
      shortLabel: 'Wildlife',
      subTypes: [
        'National park safari',
        'Bird watching',
        'Marine/coastal wildlife',
      ],
    ),
    ActivityType(
      id: 'cultural',
      label: 'Cultural Immersion Trips',
      iconData: Icons.temple_hindu,
      sceneryAsset: 'assets/scenery/culture.jpg',
      shortLabel: 'Culture',
      subTypes: [
        'Heritage & monuments',
        'Village homestays',
        'Festival tourism',
        'Craft & food trails',
        'Pilgrimage',
      ],
    ),
    ActivityType(
      id: 'wellness',
      label: 'Wellness & Relaxation Escapes',
      iconData: Icons.spa,
      sceneryAsset: 'assets/scenery/wellness.jpg',
      shortLabel: 'Wellness',
      subTypes: [
        'Yoga & meditation retreat',
        'Ayurveda & spa',
        'Nature/forest bathing',
        'Silent retreat',
      ],
    ),
    ActivityType(
      id: 'road_trip',
      label: 'Road Trips',
      iconData: Icons.directions_car,
      sceneryAsset: 'assets/scenery/roadtrip.jpg',
      shortLabel: 'Road trips',
      subTypes: [
        'Mountain pass drives',
        'Coastal drives',
        'Desert circuits',
        'Multi-state loops',
      ],
    ),
  ];

  static ActivityType? forCategory(String label) {
    for (final activity in staticActivities) {
      if (activity.label == label) return activity;
    }
    return null;
  }
}
