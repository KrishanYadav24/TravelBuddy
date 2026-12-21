import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

class OnlineMapTiles extends StatelessWidget {
  const OnlineMapTiles({super.key});

  @override
  Widget build(BuildContext context) => TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'com.travelbuddy.app',
    tileProvider: _CachedOnlineTiles(),
  );
}

class OnlineMapAttribution extends StatelessWidget {
  const OnlineMapAttribution({
    super.key,
    this.alignment = Alignment.bottomRight,
  });
  final Alignment alignment;

  @override
  Widget build(BuildContext context) => SimpleAttributionWidget(
    source: const Text('OpenStreetMap contributors'),
    alignment: alignment,
    onTap: () =>
        launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
  );
}

class _CachedOnlineTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      CachedNetworkImageProvider(
        getTileUrl(coordinates, options),
        headers: headers,
      );
}
