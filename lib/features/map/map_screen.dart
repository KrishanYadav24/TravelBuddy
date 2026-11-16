import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/debug_navigation_drawer.dart';
import '../../core/widgets/sos_floating_button.dart';
import '../../models/destination.dart';
import '../browse_by_state/providers/state_provider.dart';
import '../profile/providers/profile_provider.dart';
import '../../services/recommendation/recommendation_strategy.dart';
import 'providers/map_filter_provider.dart';
import '../itinerary/providers/itinerary_provider.dart';
import 'widgets/destination_card.dart';
import 'widgets/map_filter_modal.dart';

class MapScreen extends ConsumerStatefulWidget {
  final String? selectModeForTripId;

  const MapScreen({
    super.key,
    this.selectModeForTripId,
  });

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();
  String? _selectedDestinationId;

  // Default initial camera position for India
  static const LatLng _indiaCenter = LatLng(22.5937, 78.9629);
  static const double _initialZoom = 4.8;

  final ScrollController _listScrollController = ScrollController();

  @override
  void dispose() {
    _mapController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _recenterToIndia() {
    _mapController.move(_indiaCenter, _initialZoom);
  }

  void _onSelectDestination(Destination dest, {bool centerMap = true}) {
    setState(() {
      _selectedDestinationId = dest.id;
    });

    if (centerMap) {
      _mapController.move(
        LatLng(dest.lat, dest.lng),
        9.0,
      );
    }
  }

  /// Get marker color based on destination category
  Color _getCategoryColor(Destination dest) {
    switch (dest.category) {
      case 'Trekking & Hiking':
        return Colors.green;
      case 'Wildlife & Safari Expeditions':
        return Colors.orange;
      case 'Cultural Immersion Trips':
        return Colors.amber.shade700;
      case 'Wellness & Relaxation Escapes':
        return Colors.pink;
      case 'Road Trips':
        return Colors.blue;
      default:
        return Colors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredDestinations = ref.watch(filteredDestinationsProvider);
    final filterState = ref.watch(mapFilterProvider);
    final selectedState = ref.watch(selectedStateProvider);

    final profile = ref.watch(userProfileProvider);

    // Sort destinations by category-aware recommendation score
    final sortedDestinations = List<Destination>.from(filteredDestinations)
      ..sort((a, b) {
        final strategyA = RecommendationStrategyFactory.getStrategy(a.category);
        final strategyB = RecommendationStrategyFactory.getStrategy(b.category);

        final scoreA = strategyA.calculateScore(destination: a, profile: profile);
        final scoreB = strategyB.calculateScore(destination: b, profile: profile);

        return scoreB.compareTo(scoreA);
      });

    // Build markers for flutter_map
    final List<Marker> markers = sortedDestinations.map((dest) {
      final isSelected = dest.id == _selectedDestinationId;
      final color = isSelected ? Colors.red : _getCategoryColor(dest);

      return Marker(
        point: LatLng(dest.lat, dest.lng),
        width: 40,
        height: 40,
        child: GestureDetector(
          onTap: () => _onSelectDestination(dest, centerMap: true),
          child: Tooltip(
            message: '${dest.name}\n${dest.state} • ${dest.category}',
            child: Icon(
              Icons.location_on,
              color: color,
              size: isSelected ? 40 : 32,
              shadows: const [
                Shadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2)),
              ],
            ),
          ),
        ),
      );
    }).toList();

    return Scaffold(
      endDrawer: const DebugNavigationDrawer(),
      body: Stack(
        children: [
          // 1. Full-screen FlutterMap Widget (OpenStreetMap)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _indiaCenter,
              initialZoom: _initialZoom,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.travelbuddy.app',
              ),
              MarkerLayer(markers: markers),
              const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
                alignment: Alignment.centerRight,
              ),
            ],
          ),

          // 2. Transparent/Frosted Top App Bar Overlay
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + 8,
                left: 16,
                right: 16,
                bottom: 12,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.88),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x0F000000),
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.selectModeForTripId != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add_location_alt, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'Selection Mode: Tap a spot to add it to your trip',
                              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ),
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: Colors.white),
                            onPressed: () => context.pop(),
                            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      // Back Button
                      IconButton(
                        icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
                        onPressed: () => context.canPop() ? context.pop() : context.go('/browse-by-state'),
                        tooltip: 'Back',
                      ),
                      const SizedBox(width: 4),

                  // Search TextField OR Active State Filter Chip
                  Expanded(
                    child: selectedState != null && selectedState.isNotEmpty
                        ? Container(
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.primary),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.location_on, size: 18, color: AppColors.primary),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'State: $selectedState',
                                    style: AppTypography.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                // Clear State Filter Button "x"
                                GestureDetector(
                                  onTap: () {
                                    ref.read(selectedStateProvider.notifier).clearState();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : Container(
                            height: 42,
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                const Icon(Icons.search, size: 20, color: AppColors.textSecondary),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Search destinations or states...',
                                    style: AppTypography.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textSecondary,
                                      fontSize: 13,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(width: 8),

                  // Filter Modal Button
                  Stack(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.tune,
                          color: filterState.hasActiveFilters
                              ? AppColors.accent
                              : AppColors.textPrimary,
                        ),
                        tooltip: 'Filter Destinations',
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (context) => const MapFilterModal(),
                          );
                        },
                      ),
                      if (filterState.hasActiveFilters)
                        Positioned(
                          right: 8,
                          top: 8,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),

          // 3. Floating Action Buttons: Recenter & SOS Emergency Button
          Positioned(
            right: 16,
            bottom: MediaQuery.of(context).size.height * 0.20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SosFloatingButton(),
                const SizedBox(height: 10),
                FloatingActionButton.small(
                  heroTag: 'recenter_fab',
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.primary,
                  onPressed: _recenterToIndia,
                  tooltip: 'Recenter to India View',
                  child: const Icon(Icons.center_focus_strong),
                ),
              ],
            ),
          ),

          // 4. Draggable Scrollable Bottom Sheet
          DraggableScrollableSheet(
            initialChildSize: 0.22,
            minChildSize: 0.14,
            maxChildSize: 0.72,
            builder: (context, scrollController) {
              return Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20.0)),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x1F000000),
                      blurRadius: 16,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Sheet Drag Handle & Title Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Column(
                        children: [
                          Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(
                              color: AppColors.border,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                selectedState != null && selectedState.isNotEmpty
                                    ? 'Trails in $selectedState'
                                    : 'Recommended for now',
                                style: AppTypography.textTheme.bodyLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${sortedDestinations.length} spots',
                                  style: AppTypography.textTheme.bodyMedium?.copyWith(
                                    color: AppColors.primary,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),

                    // Destination List
                    Expanded(
                      child: sortedDestinations.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.explore_off, size: 40, color: AppColors.textSecondary),
                                  const SizedBox(height: 8),
                                  Text(
                                    selectedState != null
                                        ? 'No spots found in $selectedState.'
                                        : 'No destinations match your filters.',
                                    style: AppTypography.textTheme.bodyMedium?.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  if (selectedState != null)
                                    TextButton(
                                      onPressed: () => ref.read(selectedStateProvider.notifier).clearState(),
                                      child: const Text('Clear State Filter'),
                                    )
                                  else
                                    TextButton(
                                      onPressed: () => ref.read(mapFilterProvider.notifier).resetFilters(),
                                      child: const Text('Clear Filters'),
                                    ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              controller: scrollController,
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              itemCount: sortedDestinations.length,
                              itemBuilder: (context, index) {
                                final dest = sortedDestinations[index];
                                final isSelected = dest.id == _selectedDestinationId;

                                return Column(
                                  children: [
                                    DestinationCard(
                                      destination: dest,
                                      isSelected: isSelected,
                                      onTap: () {
                                        if (widget.selectModeForTripId != null) {
                                          ref
                                              .read(itineraryProvider.notifier)
                                              .addStop(widget.selectModeForTripId!, dest.id);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Added "${dest.name}" to trip'),
                                              backgroundColor: AppColors.accent,
                                            ),
                                          );
                                          context.pop();
                                        } else {
                                          _onSelectDestination(dest, centerMap: true);
                                        }
                                      },
                                    ),
                                    if (widget.selectModeForTripId != null)
                                      Padding(
                                        padding: const EdgeInsets.only(bottom: 8.0),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: AppColors.accent,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(10),
                                              ),
                                            ),
                                            onPressed: () {
                                              ref
                                                  .read(itineraryProvider.notifier)
                                                  .addStop(widget.selectModeForTripId!, dest.id);
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                SnackBar(
                                                  content: Text('Added "${dest.name}" to trip'),
                                                  backgroundColor: AppColors.accent,
                                                ),
                                              );
                                              context.pop();
                                            },
                                            icon: const Icon(Icons.add_circle, size: 18),
                                            label: Text('Add "${dest.name}" to Trip'),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
