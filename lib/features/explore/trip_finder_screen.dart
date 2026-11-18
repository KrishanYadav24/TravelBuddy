import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../models/destination.dart';
import '../../services/destination_repository.dart';
import '../itinerary/planning/trip_budget_screen.dart';

const _cities = {
  'Bengaluru': LatLng(12.97, 77.59),
  'Chennai': LatLng(13.08, 80.27),
  'Guwahati': LatLng(26.14, 91.74),
  'Kolkata': LatLng(22.57, 88.36),
  'Mumbai': LatLng(19.08, 72.88),
  'New Delhi': LatLng(28.61, 77.21),
};

class TripFinderScreen extends ConsumerStatefulWidget {
  const TripFinderScreen({super.key});

  @override
  ConsumerState<TripFinderScreen> createState() => _TripFinderState();
}

class _TripFinderState extends ConsumerState<TripFinderScreen> {
  final _budget = TextEditingController();
  String _city = 'New Delhi';
  DifficultyLevel? _experience = DifficultyLevel.moderate;
  DateTimeRange? _dates;

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(allDestinationsProvider);
    final budget = parseRupees(_budget.text);
    final invalidBudget =
        _budget.text.trim().isNotEmpty && (budget == null || budget <= 0);
    final matches = recommendTrips(
      destinations: catalog.value ?? [],
      startingPoint: _cities[_city]!,
      dates: _dates,
      maxDifficulty: _experience,
      budgetPaise: budget,
    );
    final dateLabel = _dates == null
        ? 'Any dates'
        : '${MaterialLocalizations.of(context).formatShortDate(_dates!.start)} – ${MaterialLocalizations.of(context).formatShortDate(_dates!.end)}';

    return Scaffold(
      appBar: AppBar(title: const Text('Find a trip')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _city,
                decoration: const InputDecoration(labelText: 'Starting city'),
                items: [
                  for (final city in _cities.keys)
                    DropdownMenuItem(value: city, child: Text(city)),
                ],
                onChanged: (value) => setState(() => _city = value!),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                icon: const Icon(Icons.date_range_outlined),
                label: Text(dateLabel),
                onPressed: _chooseDates,
              ),
              if (_dates != null)
                TextButton(
                  onPressed: () => setState(() => _dates = null),
                  child: const Text('Clear dates'),
                ),
              DropdownButtonFormField<DifficultyLevel?>(
                initialValue: _experience,
                decoration: const InputDecoration(
                  labelText: 'Maximum difficulty',
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Any difficulty'),
                  ),
                  for (final level in DifficultyLevel.values)
                    DropdownMenuItem(value: level, child: Text(level.label)),
                ],
                onChanged: (value) => setState(() => _experience = value),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _budget,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Budget in INR per person',
                  errorText: invalidBudget
                      ? 'Enter an amount above zero'
                      : null,
                  helperText:
                      'Vehicle-only prices are excluded when a budget is set.',
                ),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 16),
              if (catalog.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (catalog.hasError)
                TextButton(
                  onPressed: () => ref.invalidate(allDestinationsProvider),
                  child: const Text('Retry destinations'),
                )
              else if (!invalidBudget) ...[
                Text(
                  '${matches.length} matching trips',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                if (matches.isEmpty)
                  const Text(
                    'Try extending your travel window or increasing your budget.',
                  ),
                for (final result in matches)
                  Card(
                    child: ListTile(
                      title: Text(result.destination.name),
                      subtitle: Text(
                        [
                          '${result.distanceKm.round()} km straight-line from $_city',
                          if (_dates != null)
                            'Within your dates and recommended season',
                          if (result.destination.durationDays case final days?)
                            '$days days',
                          if (result.destination.difficulty case final level?)
                            level.label,
                          result.destination.estimatedCostRange,
                        ].join(' · '),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                        '/destination/${Uri.encodeComponent(result.destination.id)}',
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _chooseDates() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: _dates,
      firstDate: now,
      lastDate: DateTime(now.year + 2, now.month, now.day),
    );
    if (range != null && mounted) setState(() => _dates = range);
  }
}

typedef TripMatch = ({Destination destination, double distanceKm});

List<TripMatch> recommendTrips({
  required List<Destination> destinations,
  required LatLng startingPoint,
  DateTimeRange? dates,
  DifficultyLevel? maxDifficulty,
  int? budgetPaise,
}) {
  final matches = <TripMatch>[];
  for (final destination in destinations) {
    final difficulty = destination.difficulty;
    if (maxDifficulty != null &&
        difficulty != null &&
        difficulty.index > maxDifficulty.index) {
      continue;
    }
    if (budgetPaise != null) {
      final price = destination.estimatedCostRange;
      final values = RegExp(r'\d[\d,]*')
          .allMatches(price)
          .map((match) => int.tryParse(match[0]!.replaceAll(',', '')))
          .nonNulls;
      if (!price.toLowerCase().contains('/ person') ||
          values.isEmpty ||
          values.reduce((a, b) => a > b ? a : b) * 100 > budgetPaise) {
        continue;
      }
    }
    if (dates != null) {
      final needed = destination.durationDays;
      if (needed == null || needed < 1) continue;
      var suitableDays = 0;
      for (
        var day = DateUtils.dateOnly(dates.start);
        !day.isAfter(dates.end);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        final suitable =
            destination.bestMonths.isEmpty ||
            destination.bestMonths.contains(day.month);
        suitableDays = suitable ? suitableDays + 1 : 0;
        if (suitableDays >= needed) break;
      }
      if (suitableDays < needed) continue;
    }
    final meters = const Distance()(
      startingPoint,
      LatLng(destination.lat, destination.lng),
    );
    matches.add((destination: destination, distanceKm: meters / 1000));
  }
  return matches..sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
}
