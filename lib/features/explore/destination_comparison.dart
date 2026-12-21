import 'package:flutter/material.dart';

import '../../models/destination.dart';

class DestinationComparison extends StatelessWidget {
  const DestinationComparison({
    super.key,
    required this.first,
    required this.second,
  });

  final Destination first;
  final Destination second;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final rows = <(String, String Function(Destination))>[
      ('State', (destination) => destination.state),
      ('Activity', (destination) => destination.category),
      ('Best months', (destination) => destination.bestTimeText),
      (
        'Duration',
        (destination) => switch (destination.durationDays) {
          null => 'Unavailable',
          1 => '1 day',
          final days => '$days days',
        },
      ),
      (
        'Difficulty',
        (destination) => destination.difficulty?.label ?? 'Unavailable',
      ),
      ('Terrain', (destination) => destination.terrainType),
      ('Estimated cost', (destination) => destination.estimatedCostRange),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Compare destinations', style: theme.headlineMedium),
              const SizedBox(height: 18),
              _pair(
                Text(first.name, style: theme.headlineSmall),
                Text(second.name, style: theme.headlineSmall),
              ),
              for (final (label, value) in rows) ...[
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 8),
                Text(label, style: theme.labelLarge),
                const SizedBox(height: 4),
                _pair(Text(value(first)), Text(value(second))),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _pair(Widget left, Widget right) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: left),
      const SizedBox(width: 16),
      Expanded(child: right),
    ],
  );
}
