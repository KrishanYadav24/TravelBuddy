import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers/itinerary_provider.dart';

class PackingChecklist extends ConsumerWidget {
  const PackingChecklist({super.key, required this.tripId});

  final String tripId;

  static const items = {
    'documents': 'Photo ID and booking confirmations',
    'money': 'Cash and payment cards',
    'power': 'Phone, charger and power bank',
    'clothing': 'Clothing and footwear for the destination',
    'water': 'Reusable water bottle',
    'medications': 'Personal medication and first-aid kit',
    'navigation': 'Downloaded route or printed directions',
    'contacts': 'Emergency contacts and accommodation address',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref
        .watch(itineraryProvider)
        .where((trip) => trip.id == tripId)
        .firstOrNull;
    if (trip == null) {
      return const Scaffold(body: Center(child: Text('Trip unavailable')));
    }
    final complete = items.keys.where(trip.packedItems.contains).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Packing checklist')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                trip.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text('$complete of ${items.length} packed'),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: complete / items.length),
              const SizedBox(height: 16),
              for (final item in items.entries)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.value),
                  value: trip.packedItems.contains(item.key),
                  onChanged: (packed) => ref
                      .read(itineraryProvider.notifier)
                      .setPackedItem(trip.id, item.key, packed ?? false),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
