import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'core/navigation/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/itinerary/providers/itinerary_provider.dart';
import 'features/offline/offline_packs.dart';
import 'features/profile/providers/profile_provider.dart';
import 'features/trails/trail_guide_screen.dart';
import 'features/wishlist/providers/wishlist_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final family in ['Fraunces', 'Inter']) {
      final license = await rootBundle.loadString('assets/fonts/$family-OFL.txt');
      yield LicenseEntryWithLineBreaks([family], license);
    }
  });

  // Initialize Hive for offline local persistence
  await Hive.initFlutter();
  await Hive.openBox<String>(kWishlistBoxName);
  await Hive.openBox<String>(kItinerariesBoxName);
  await Hive.openBox<dynamic>(kProfileBoxName);
  await Hive.openBox<String>(trailsBoxName);
  await Hive.openBox<dynamic>(offlinePacksBoxName);

  runApp(
    const ProviderScope(
      child: TravelBuddyApp(),
    ),
  );
}

class TravelBuddyApp extends StatelessWidget {
  const TravelBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TravelBuddy',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      routerConfig: appRouter,
    );
  }
}
