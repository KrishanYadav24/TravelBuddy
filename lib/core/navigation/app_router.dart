import 'package:go_router/go_router.dart';

import '../../features/activity_selector/activity_selector_screen.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/browse_by_state/browse_by_state_screen.dart';
import '../../features/community/community_screen.dart';
import '../../features/destination_detail/destination_detail_screen.dart';
import '../../features/emergency/emergency_screen.dart';
import '../../features/explore/explore_screen.dart';
import '../../features/explore/trip_finder_screen.dart';
import '../../features/itinerary/itinerary_detail_screen.dart';
import '../../features/itinerary/itinerary_screen.dart';
import '../../features/itinerary/packing_checklist.dart';
import '../../features/itinerary/planning/trip_workspace_screen.dart';
import '../../features/itinerary/planning/group_trip_screen.dart';
import '../../features/itinerary/planning/trip_budget_screen.dart';
import '../../features/map/map_screen.dart';
import '../../features/offline/offline_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/profile/my_reviews_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/trails/trail_guide_screen.dart';
import '../../features/wishlist/wishlist_screen.dart';

/// Central Router configuration utilizing GoRouter.
final GoRouter appRouter = GoRouter(
  initialLocation: '/explore',
  routes: [
    GoRoute(path: '/', redirect: (context, state) => '/explore'),
    GoRoute(
      path: '/explore',
      builder: (context, state) => const ExploreScreen(),
    ),
    GoRoute(
      path: '/trip-finder',
      builder: (context, state) => const TripFinderScreen(),
    ),
    GoRoute(
      path: '/onboarding',
      builder: (context, state) => const OnboardingScreen(),
    ),
    GoRoute(path: '/auth', builder: (context, state) => const AuthScreen()),
    GoRoute(
      path: '/activity-selector',
      builder: (context, state) => const ActivitySelectorScreen(),
    ),
    GoRoute(
      path: '/browse-by-state',
      builder: (context, state) => const BrowseByStateScreen(),
    ),
    GoRoute(
      path: '/map',
      builder: (context, state) {
        final tripId = state.uri.queryParameters['selectModeForTripId'];
        return MapScreen(selectModeForTripId: tripId);
      },
    ),
    GoRoute(
      path: '/destination/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? 'unknown';
        return DestinationDetailScreen(destinationId: id);
      },
    ),
    GoRoute(
      path: '/destination/:id/trail',
      builder: (context, state) =>
          TrailGuideScreen(destinationId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/wishlist',
      builder: (context, state) => const WishlistScreen(),
    ),
    GoRoute(
      path: '/itinerary',
      builder: (context, state) => const ItineraryScreen(),
    ),
    GoRoute(
      path: '/itinerary/:id',
      builder: (context, state) {
        final id = state.pathParameters['id'] ?? '';
        return ItineraryDetailScreen(itineraryId: id);
      },
    ),
    GoRoute(
      path: '/itinerary/:id/packing',
      builder: (context, state) =>
          PackingChecklist(tripId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/itinerary/:id/workspace',
      builder: (context, state) =>
          TripWorkspaceScreen(tripId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/itinerary/:id/group',
      builder: (context, state) =>
          GroupTripScreen(tripId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/itinerary/:id/budget',
      builder: (context, state) =>
          TripBudgetScreen(tripId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/offline',
      builder: (context, state) => OfflineScreen(
        destinationId: state.uri.queryParameters['destination'],
      ),
    ),
    GoRoute(
      path: '/community',
      builder: (context, state) => const CommunityScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/profile/reviews',
      builder: (context, state) => const MyReviewsScreen(),
    ),
    GoRoute(
      path: '/emergency',
      builder: (context, state) {
        final location = state.extra;
        if (location case (double latitude, double longitude, String? name)) {
          return EmergencyScreen(
            latitude: latitude,
            longitude: longitude,
            destinationName: name,
          );
        }
        return const EmergencyScreen();
      },
    ),
  ],
);
