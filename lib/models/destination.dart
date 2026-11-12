import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

enum DifficultyLevel {
  easy('Easy', AppColors.primaryLight),
  moderate('Moderate', AppColors.accent),
  difficult('Difficult', AppColors.accentAlt),
  expert('Expert', Color(0xFF8B0000));

  final String label;
  final Color color;

  const DifficultyLevel(this.label, this.color);
}

class DestinationReview {
  final String authorName;
  final double rating;
  final String dateStr;
  final String reviewText;
  final String? photoUrl;

  const DestinationReview({
    required this.authorName,
    required this.rating,
    required this.dateStr,
    required this.reviewText,
    this.photoUrl,
  });
}

class Destination {
  final String id;
  final String name;
  final String category; // e.g. "Trekking & Hiking", "Wildlife & Safari Expeditions", "Cultural Immersion Trips", "Wellness & Relaxation Escapes", "Road Trips"
  final String? subType;
  final List<String> activityTypes;
  final String state;
  final String region;
  final double lat;
  final double lng;
  final DifficultyLevel? difficulty;
  final int? durationDays;
  final int? altitudeMeters;
  final String terrainType;
  final String description;
  final List<String> photoUrls;
  final List<int> bestMonths; // 1 = Jan, 12 = Dec
  final double avgRating;
  final int reviewCount;

  // Category-specific optional fields
  final String? wellnessFocus;
  final String? programSchedule;
  final List<String>? culturalHighlights;
  final int? routeDistanceKm;
  final List<String>? suggestedStops;
  final bool? familyFriendly;

  // Detail fields
  final bool hasActiveAlert;
  final String? activeAlertText;
  final String permitInfo;
  final String nearestHospital;
  final String networkCoverage;
  final String estimatedCostRange;
  final List<DestinationReview> mockReviews;

  const Destination({
    required this.id,
    required this.name,
    this.category = 'Trekking & Hiking',
    this.subType,
    required this.activityTypes,
    required this.state,
    required this.region,
    required this.lat,
    required this.lng,
    this.difficulty,
    this.durationDays,
    this.altitudeMeters,
    this.terrainType = 'Scenic',
    required this.description,
    required this.photoUrls,
    required this.bestMonths,
    required this.avgRating,
    required this.reviewCount,
    this.wellnessFocus,
    this.programSchedule,
    this.culturalHighlights,
    this.routeDistanceKm,
    this.suggestedStops,
    this.familyFriendly,
    this.hasActiveAlert = false,
    this.activeAlertText,
    this.permitInfo = 'No special permits required for Indian citizens. Carry valid photo ID.',
    this.nearestHospital = 'District Hospital (approx. 25km from base location).',
    this.networkCoverage = 'Moderate BSNL/Jio coverage at base. Patchy in remote areas.',
    this.estimatedCostRange = '₹4,000 - ₹8,500 / person',
    this.mockReviews = const [],
  });

  /// Returns true if the current month is in [bestMonths]
  bool isGoodTimeNow() {
    final currentMonth = DateTime.now().month;
    return bestMonths.isEmpty || bestMonths.contains(currentMonth);
  }

  /// Returns readable best time text string (e.g., "Jul - Sep")
  String get bestTimeText {
    if (bestMonths.isEmpty) return 'Year round';
    const monthNames = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final months = bestMonths.where((month) => month >= 1 && month <= 12).toSet();
    if (months.isEmpty) return 'Unavailable';
    if (months.length == 12) return 'Year round';

    final ranges = <String>[];
    for (final start in months) {
      final previousMonth = start == 1 ? 12 : start - 1;
      if (months.contains(previousMonth)) continue;
      var end = start;
      while (months.contains(end % 12 + 1)) {
        end = end % 12 + 1;
      }
      final startLabel = monthNames[start - 1];
      ranges.add(start == end ? startLabel : '$startLabel–${monthNames[end - 1]}');
    }
    return ranges.join(', ');
  }
}
