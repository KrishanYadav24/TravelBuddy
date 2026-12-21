# TravelBuddy

Explore 20 Indian destinations across trekking, wildlife, culture, wellness, and road trips. Browse and compare the catalog, find trips that fit your dates and budget, and take your saved itinerary, packing list, and imported trail tracks offline.

## Run locally

Use Flutter with Dart 3.13.3 or newer within Dart 3.

```sh
flutter pub get
flutter run
```

The catalog, trip planning, and GPX import need no credentials. Interactive online maps use Flutter Map and OpenStreetMap with a viewing cache and visible attribution. [OpenStreetMap tile policy](https://operations.osmfoundation.org/policies/tiles/)

### Optional provider configuration

Copy `travelbuddy.example.json` to `travelbuddy.local.json` and launch with:

```sh
flutter run --dart-define-from-file=travelbuddy.local.json
```

- **Live forecasts.** Set `USE_MOCK_DATA` to `false` and add `OPENWEATHER_API_KEY`. The app groups OpenWeather forecast slots by local day and labels fallback samples. A public release should use a rate-limited weather proxy because build-time values are visible in the compiled app. [OpenWeather Forecast API](https://openweathermap.org/api/forecast5)
- **Offline basemaps.** Set `OFFLINE_TILE_URL` to a direct HTTPS raster XYZ URL with `{z}`, `{x}`, and `{y}`, and supply the provider's required wording in `OFFLINE_TILE_ATTRIBUTION`. Use a provider or self-hosted server that explicitly permits offline downloads and offers PNG, JPEG, or WebP tiles. Web deployments also need provider CORS support. Avoid unrestricted provider secrets in client builds. Public OpenStreetMap tile endpoints are blocked from offline region downloads. [OpenStreetMap tile policy](https://operations.osmfoundation.org/policies/tiles/)
- **Region downloads.** Pick a catalog stop or enter a center point. The app fetches and saves raster tiles for zooms 10–13, shows actual received bytes, and supports cancellation and deletion. It enforces limits of 220 tiles and 24 MiB per region and 100 MiB of saved tile data per device. Reopen the saved region to view it without contacting the tile provider.

The local JSON file is ignored by Git. Rotate any provider credentials that were previously committed.

## Plan and share a trip

| Feature | Where to use it |
| --- | --- |
| **Find a trip** | On Explore, choose a starting city, travel dates, difficulty, and optional per-person budget. The results use catalog seasons, durations, and price ranges. Distances are straight-line estimates. |
| **Trip brief and daily schedule** | Open a trip's workspace to save meeting points, booking references, notes, timed stops, and the packing checklist. Overlapping times are flagged and dates group the stops. |
| **PDF and calendar** | Share a PDF from the trip workspace or export dated stops as an ICS file for another calendar app. The PDF includes the trip brief, so share it with intended recipients. [iCalendar specification](https://www.rfc-editor.org/rfc/rfc5545.html) |
| **Budget and expenses** | Add category estimates and actual INR expenses. Select a payer and travelers to split an expense equally. Group balances round to the paise and balance exactly. |
| **Travel group** | Share a group plan file from the group screen. Your friends can import it from Trips, record votes or packing assignments, and share an update back. Applying an update from the same group replaces the shared itinerary and keeps local booking references and expenses. This is a private file-sharing workflow with no cloud account or live sync. |
| **Trail guides** | Open a destination's Route Map tab and choose Trail guide and GPX. Imported tracks are stored on-device, can be shared again, and display route geometry and available elevation in airplane mode. The guide links current-access questions to official sources where available. [GPX format](https://www.topografix.com/gpx/1/1/) |
| **Offline maps** | Open Offline maps from a trip, a trail guide, or the navigation menu. A downloaded region centered on a destination includes an overlay for that destination's saved GPX. |

Official guidance is seeded for [Valley of Flowers](https://uttarakhandtourism.gov.in/explore/valley-of-flowers) and [Kaziranga](https://nagaon.assam.gov.in/tourist-place-detail/220). Imported tracks remain user-supplied. Live permit and closure coverage depends on the local authority.

## Production follow-ups

- Add more dated official sources and licensed, verified GPX tracks to the destination catalog.
- Add Firebase Auth, Firestore access rules, and App Check for invitation access, cloud sync, and real-time group plan edits. Add moderation and reporting before enabling public community posting. [Firebase for Flutter](https://firebase.google.com/docs/flutter/setup)
- Add an approved production tile service, run an on-device airplane-mode release check, and configure a server-side weather proxy.
- Add road routing for supported trips and connect real device location to SOS after permissions and platform behavior are verified.

The illustrative scenery and the licensed Fraunces and Inter fonts are bundled in `assets/`.

## Checks

```sh
flutter analyze
flutter test
```
