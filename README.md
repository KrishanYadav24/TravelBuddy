# TravelBuddy

Explore 20 curated Indian destinations across trekking, wildlife, culture, wellness, and road trips. Search the catalog, check seasonal windows, compare two destinations, and save favorites. Build a trip, check off a packing list, and copy the itinerary to share. The catalog, scenery, saved places, and trip plans work without an account.

## Run locally

Use Flutter with Dart 3.13.3 or newer within Dart 3.

```sh
flutter pub get
flutter run
```

Explore, comparison, and trip planning require no API credentials. The map screens in this branch use Google Maps for Flutter. Enable Maps SDK for Android, Maps SDK for iOS, or Maps JavaScript API for the clients you ship and configure a restricted key on each platform. [Google Maps for Flutter setup](https://developers.google.com/maps/flutter-package/config)

### Optional live weather

Copy `travelbuddy.example.json` to `travelbuddy.local.json`, set `USE_MOCK_DATA` to `false`, and fill in `OPENWEATHER_API_KEY`. Then run:

```sh
flutter run --dart-define-from-file=travelbuddy.local.json
```

TravelBuddy uses the OpenWeather 5 Day / 3 Hour Forecast and groups readings by the destination's local day. The weather card labels sample data when the request is unavailable. Build-time values are visible in the compiled app. For a public release, keep the provider key on a backend that enforces rate limits and caches responses. [OpenWeather Forecast API](https://openweathermap.org/api/forecast5)

The previous `.env` setup has been replaced by the local JSON configuration. Rotate any provider credentials that were previously committed.

## Project review and roadmap

| Area | What exists today | Recommended next step |
| --- | --- | --- |
| Discover | A bundled catalog, category scenery, search, seasonal filters, comparisons, and a map | Add a validated destination schema and admin publishing flow. Attach exact-site photographs with verified credits. Add verified permits, access dates, closures, and source timestamps. |
| Plan | Hive-backed favorites, ordered trip stops, dates, packing lists, and copyable plans | Add per-day budgets and notes, human-readable PDF export, conflict-aware sync, and shared itineraries. |
| Maps | Interactive destination map and stop previews. The offline manager simulates downloads | Add mobile offline style packs and bounded tile regions, real byte counts, cancel/retry, and airplane-mode tests. Add routing for road trips and vetted GPX tracks with elevation profiles for treks. |
| Account and community | Demo accounts, local profile data, and mock community/review repositories | Implement sign-in, Firestore rules, cloud sync, reporting, and a moderation queue before enabling public posts or review uploads. |
| Conditions and SOS | Optional weather forecast, sample fallback, destination coordinate sharing, and the verified national emergency dialer | Add permission-based device location, verified region-specific resources, and timestamped closure or severe-weather feeds. Validate the flows on real phones with location denied and in airplane mode. [Ministry of Home Affairs](https://www.mha.gov.in/scheme/dial-112-emergency-response-support-system-erss) |

### API choices

| Use | Service | Setup and status |
| --- | --- | --- |
| Weather | OpenWeather 5 Day / 3 Hour Forecast | Optional and wired. Use a development key locally and a backend proxy for production. [API docs](https://openweathermap.org/api/forecast5) |
| Online maps | Google Maps Platform | Present in this branch. Enable the SDK or JavaScript API for each target and configure a restricted key. [Setup](https://developers.google.com/maps/flutter-package/config) |
| Offline maps | Mapbox Maps SDK for Flutter | Proposed for Android and iOS. Replace simulation with real style and tile region downloads. Public OpenStreetMap tile servers prohibit bulk download. [Mapbox offline example](https://docs.mapbox.com/flutter/maps/examples/offline/) · [OSM tile policy](https://operations.osmfoundation.org/policies/tiles/) |
| Route geometry | Mapbox Directions API | Proposed for driving and supported walking routes. Pair with verified GPX tracks where a trek requires trail-specific coverage. [Directions API](https://docs.mapbox.com/api/navigation/directions/) |
| Accounts and sync | Firebase Auth, Firestore, Cloud Storage, App Check, and FCM | Proposed. Add Auth and Firestore rules first, then media and notifications. [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup) · [App Check](https://firebase.google.com/docs/app-check) |
| Nearby search | Google Places API (New) | Optional for points of interest and hospital lookup. Use device location with consent and verify emergency-resource details independently. [Places API](https://developers.google.com/maps/documentation/places/web-service/overview) |

The first release milestone should be reliable offline maps and verified destination data. Account sync and public community features can follow once authentication and moderation are in place.

### Scenery

The JPEGs in `assets/scenery/` were created with built-in image generation as illustrative category backgrounds. The prompts requested natural, editorial landscape images with no text. The subjects were a Himalayan footpath at dawn, an Assam rhino in floodplain grass, a southern Indian sandstone temple courtyard, quiet Kerala backwaters, and a winding Ladakh mountain road.

TravelBuddy ships Fraunces and Inter with their SIL Open Font Licenses in `assets/fonts/` so typography loads without a network request.

## Checks

```sh
flutter analyze
flutter test
```
