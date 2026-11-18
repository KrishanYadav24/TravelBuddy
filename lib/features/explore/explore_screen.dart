import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/debug_navigation_drawer.dart';
import '../../core/widgets/destination_photo.dart';
import '../../models/activity_type.dart';
import '../../models/destination.dart';
import '../../services/destination_repository.dart';
import '../wishlist/providers/wishlist_provider.dart';
import 'destination_comparison.dart';

class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  final _search = TextEditingController();
  ActivityType? _activity;
  bool _inSeason = false;
  bool _savedOnly = false;
  final Map<String, Destination> _comparison = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _search.clear();
      _activity = null;
      _inSeason = false;
      _savedOnly = false;
    });
  }

  void _toggleComparison(Destination destination) {
    setState(() {
      if (_comparison.containsKey(destination.id)) {
        _comparison.remove(destination.id);
      } else if (_comparison.length < 2) {
        _comparison[destination.id] = destination;
      }
    });
  }

  void _showComparison() {
    final pair = _comparison.values.toList();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .85,
      ),
      builder: (context) =>
          DestinationComparison(first: pair.first, second: pair.last),
    );
  }

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(allDestinationsProvider);
    final saved = ref.watch(wishlistProvider);
    final searchTerms = _search.text.trim().toLowerCase().split(RegExp(r'\s+'));

    return Scaffold(
      endDrawer: const DebugNavigationDrawer(),
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.explore_outlined),
            SizedBox(width: 8),
            Text('TravelBuddy', style: TextStyle(color: AppColors.primary)),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          const routes = ['', '/map', '/wishlist', '/itinerary'];
          if (index != 0) context.push(routes[index]);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            label: 'Explore',
          ),
          NavigationDestination(icon: Icon(Icons.map_outlined), label: 'Map'),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            label: 'Saved',
          ),
          NavigationDestination(
            icon: Icon(Icons.luggage_outlined),
            label: 'Trips',
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1160),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
                  sliver: SliverToBoxAdapter(
                    child: _ExploreHero(activity: _activity),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: _search,
                          onChanged: (_) => setState(() {}),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            labelText: 'Search destinations',
                            hintText: 'Try Ladakh, safaris or coastal drives',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear search',
                                    icon: const Icon(Icons.close),
                                    onPressed: () => setState(_search.clear),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: const Text('All trips'),
                                selected: _activity == null,
                                onSelected: (_) =>
                                    setState(() => _activity = null),
                              ),
                              for (final activity
                                  in ActivityType.staticActivities)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: ChoiceChip(
                                    avatar: Icon(activity.iconData, size: 16),
                                    label: Text(activity.shortLabel),
                                    selected: _activity == activity,
                                    onSelected: (selected) => setState(() {
                                      _activity = selected ? activity : null;
                                    }),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilterChip(
                              label: const Text('In season now'),
                              selected: _inSeason,
                              onSelected: (selected) =>
                                  setState(() => _inSeason = selected),
                            ),
                            FilterChip(
                              label: const Text('Saved only'),
                              selected: _savedOnly,
                              onSelected: (selected) =>
                                  setState(() => _savedOnly = selected),
                            ),
                          ],
                        ),
                        if (_comparison.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              for (final destination in _comparison.values)
                                InputChip(
                                  label: Text(destination.name),
                                  onDeleted: () =>
                                      _toggleComparison(destination),
                                ),
                              FilledButton.tonalIcon(
                                onPressed: _comparison.length == 2
                                    ? _showComparison
                                    : null,
                                icon: const Icon(Icons.compare_arrows),
                                label: Text(
                                  'Compare (${_comparison.length}/2)',
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                ...catalog.when(
                  loading: () => const [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                  ],
                  error: (_, _) => [
                    SliverToBoxAdapter(
                      child: Center(
                        child: TextButton.icon(
                          onPressed: () =>
                              ref.invalidate(allDestinationsProvider),
                          icon: const Icon(Icons.refresh),
                          label: const Text(
                            'Could not load destinations. Retry',
                          ),
                        ),
                      ),
                    ),
                  ],
                  data: (destinations) {
                    final matches = destinations.where((destination) {
                      if (_activity != null &&
                          destination.category != _activity!.label) {
                        return false;
                      }
                      if (_inSeason && !destination.isGoodTimeNow()) {
                        return false;
                      }
                      if (_savedOnly && !saved.contains(destination.id)) {
                        return false;
                      }
                      final keywords = [
                        destination.name,
                        destination.region,
                        destination.state,
                        destination.category,
                        destination.subType,
                        destination.terrainType,
                      ].nonNulls.join(' ').toLowerCase();
                      return searchTerms.every(keywords.contains);
                    }).toList();

                    return [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                          child: Text(
                            '${matches.length} ${matches.length == 1 ? 'destination' : 'destinations'}',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                        ),
                      ),
                      if (matches.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                const Text(
                                  'No destinations match these filters.',
                                ),
                                TextButton(
                                  onPressed: _clearFilters,
                                  child: const Text('Clear filters'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverGrid.builder(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 385,
                                mainAxisExtent: 236,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                              ),
                          itemCount: matches.length,
                          itemBuilder: (context, index) {
                            final destination = matches[index];
                            return _ExploreCard(
                              key: ValueKey(destination.id),
                              destination: destination,
                              saved: saved.contains(destination.id),
                              comparing: _comparison.containsKey(
                                destination.id,
                              ),
                              onCompare:
                                  _comparison.length < 2 ||
                                      _comparison.containsKey(destination.id)
                                  ? () => _toggleComparison(destination)
                                  : null,
                              onSave: () => ref
                                  .read(wishlistProvider.notifier)
                                  .toggleWishlist(destination.id),
                            );
                          },
                        ),
                      ),
                    ];
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExploreHero extends StatelessWidget {
  const _ExploreHero({required this.activity});

  final ActivityType? activity;

  @override
  Widget build(BuildContext context) {
    final scenery = activity ?? ActivityType.staticActivities.first;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              scenery.sceneryAsset,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    Color(0xF217241C),
                    Color(0x9917241C),
                    Color(0x1617241C),
                  ],
                ),
              ),
            ),
          ),
          Container(
            constraints: const BoxConstraints(
              minHeight: 290,
              minWidth: double.infinity,
            ),
            padding: const EdgeInsets.all(24),
            alignment: Alignment.bottomLeft,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity?.label ?? 'Discover India,\nyour way',
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                    color: Colors.white,
                    fontSize: 40,
                    height: 1.05,
                  ),
                ),
                if (activity == null) ...[
                  const SizedBox(height: 12),
                  const Text(
                    'Find a place, pick a season, and plan your trip.',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
                const SizedBox(height: 18),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    FilledButton.icon(
                      onPressed: () => context.push('/browse-by-state'),
                      icon: const Icon(Icons.location_on_outlined),
                      label: const Text('Browse by state'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => context.push('/trip-finder'),
                      icon: const Icon(Icons.tune),
                      label: const Text('Find a trip'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExploreCard extends StatelessWidget {
  const _ExploreCard({
    super.key,
    required this.destination,
    required this.saved,
    required this.onSave,
    required this.comparing,
    required this.onCompare,
  });

  final Destination destination;
  final bool saved;
  final VoidCallback onSave;
  final bool comparing;
  final VoidCallback? onCompare;

  @override
  Widget build(BuildContext context) {
    final category = ActivityType.forCategory(destination.category);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () =>
            context.push('/destination/${Uri.encodeComponent(destination.id)}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DestinationPhoto(destination),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton.filled(
                      tooltip: comparing
                          ? 'Remove ${destination.name} from comparison'
                          : 'Compare ${destination.name}',
                      onPressed: onCompare,
                      icon: Icon(
                        comparing ? Icons.check : Icons.compare_arrows,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filled(
                      tooltip: saved
                          ? 'Remove ${destination.name} from saved'
                          : 'Save ${destination.name}',
                      onPressed: onSave,
                      icon: Icon(
                        saved ? Icons.bookmark : Icons.bookmark_outline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    destination.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    '${destination.state} · ${category?.shortLabel ?? destination.category}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (destination.bestMonths.isNotEmpty)
                    Text(
                      'Best months ${destination.bestTimeText}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
