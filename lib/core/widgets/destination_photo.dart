import 'package:flutter/material.dart';

import '../../models/activity_type.dart';
import '../../models/destination.dart';

/// Shows catalog photography when available and bundled category art otherwise.
class DestinationPhoto extends StatelessWidget {
  const DestinationPhoto(this.destination, {super.key, this.photoUrl});

  final Destination destination;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final category = ActivityType.forCategory(destination.category);
    final fallback = Image.asset(
      (category ?? ActivityType.staticActivities.first).sceneryAsset,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );
    final source = photoUrl ?? destination.photoUrls.firstOrNull;
    if (source == null || source.isEmpty) return fallback;

    return Image.network(
      source,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
