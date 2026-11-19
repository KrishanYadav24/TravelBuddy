import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const offlinePacksBoxName = 'offline_tile_packs_v1';
const minOfflineZoom = 10;
const maxOfflineZoom = 13;
const offlinePackLimitBytes = 24 * 1024 * 1024;
const _tileLimitBytes = 1024 * 1024;
const maxOfflineTiles = 220;

typedef OfflineTile = ({int z, int x, int y});

String tileKey(OfflineTile tile) => '${tile.z}/${tile.x}/${tile.y}';

class OfflineTileSource {
  OfflineTileSource(this.template, this.attribution) {
    final uri = url((z: 10, x: 735, y: 419));
    final allowed =
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        uri.host != 'openstreetmap.org' &&
        !uri.host.endsWith('.openstreetmap.org');
    if (!allowed ||
        attribution.trim().isEmpty ||
        !['{z}', '{x}', '{y}'].every(template.contains)) {
      throw const FormatException(
        'Configure an HTTPS tile source that permits offline downloads.',
      );
    }
  }

  final String template;
  final String attribution;

  Uri url(OfflineTile tile) => Uri.parse(
    template
        .replaceAll('{z}', '${tile.z}')
        .replaceAll('{x}', '${tile.x}')
        .replaceAll('{y}', '${tile.y}'),
  );
}

class OfflineArea {
  const OfflineArea({
    required this.name,
    required this.center,
    required this.radiusKm,
    this.destinationId,
  });
  final String name;
  final LatLng center;
  final int radiusKm;
  final String? destinationId;

  LatLng get southWest => _corner(-1);
  LatLng get northEast => _corner(1);

  LatLng _corner(int direction) {
    final lat = center.latitude + direction * radiusKm / 110.6;
    final longitudeKm = 111.3 * math.cos(center.latitude * math.pi / 180);
    final lng = center.longitude + direction * radiusKm / longitudeKm;
    return LatLng(
      lat.clamp(-85, 85).toDouble(),
      lng.clamp(-179.99999, 179.99999).toDouble(),
    );
  }

  List<OfflineTile> get tiles {
    if (!center.latitude.isFinite ||
        !center.longitude.isFinite ||
        center.latitude.abs() > 84 ||
        center.longitude.abs() > 179.9 ||
        radiusKm < 1 ||
        radiusKm > 12) {
      throw const FormatException(
        'The selected region is outside the supported map area.',
      );
    }
    final sw = southWest;
    final ne = northEast;
    final tiles = <OfflineTile>[];
    for (var zoom = minOfflineZoom; zoom <= maxOfflineZoom; zoom++) {
      final scale = (1 << zoom).toDouble();
      int x(double longitude) => ((longitude + 180) / 360 * scale).floor();
      int y(double latitude) {
        final radians = latitude * math.pi / 180;
        return ((1 -
                    math.log(math.tan(radians) + 1 / math.cos(radians)) /
                        math.pi) *
                scale /
                2)
            .floor();
      }

      for (var column = x(sw.longitude); column <= x(ne.longitude); column++) {
        for (var row = y(ne.latitude); row <= y(sw.latitude); row++) {
          if (tiles.length >= maxOfflineTiles) {
            throw const FormatException('Choose a smaller radius.');
          }
          tiles.add((z: zoom, x: column, y: row));
        }
      }
    }
    return tiles;
  }
}

class OfflinePack {
  const OfflinePack({
    required this.id,
    required this.area,
    required this.attribution,
    required this.tiles,
  });
  final String id;
  final OfflineArea area;
  final String attribution;
  final Map<String, Uint8List> tiles;

  int get bytes => tiles.values.fold(0, (total, tile) => total + tile.length);
  Map<String, Object> toMap() => {
    'name': area.name,
    'lat': area.center.latitude,
    'lng': area.center.longitude,
    'radius': area.radiusKm,
    'destinationId': area.destinationId ?? '',
    'attribution': attribution,
    'tiles': tiles,
    'bytes': bytes,
  };

  factory OfflinePack.fromMap(String id, Map<dynamic, dynamic> map) =>
      OfflinePack(
        id: id,
        area: OfflineArea(
          name: map['name'] as String,
          center: LatLng(map['lat'] as double, map['lng'] as double),
          radiusKm: map['radius'] as int,
          destinationId: map['destinationId'] as String?,
        ),
        attribution: map['attribution'] as String,
        tiles: Map<String, Uint8List>.from(map['tiles'] as Map),
      );
}

typedef OfflineProgress = ({int completed, int total, int bytes});

Future<OfflinePack> downloadOfflinePack({
  required OfflineArea area,
  required OfflineTileSource source,
  required http.Client client,
  required Future<void> cancelled,
  required bool Function() isCancelled,
  required void Function(OfflineProgress) onProgress,
}) async {
  final coordinates = area.tiles;
  final tiles = <String, Uint8List>{};
  var totalBytes = 0;
  onProgress((completed: 0, total: coordinates.length, bytes: 0));
  for (final coordinate in coordinates) {
    if (isCancelled()) throw const OfflineDownloadCancelled();
    final request = http.AbortableRequest(
      'GET',
      source.url(coordinate),
      abortTrigger: cancelled,
    )..followRedirects = false;
    if (!kIsWeb) {
      request.headers['User-Agent'] = 'TravelBuddy/1.0 offline-region';
    }
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 15));
    final type = response.headers['content-type']?.split(';').first;
    if (response.statusCode != 200 ||
        !{'image/png', 'image/jpeg', 'image/webp'}.contains(type)) {
      await response.stream.listen((_) {}).cancel();
      throw const FormatException('The provider did not return a raster tile.');
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.stream.timeout(
      const Duration(seconds: 15),
    )) {
      if (builder.length + chunk.length > _tileLimitBytes ||
          totalBytes + builder.length + chunk.length > offlinePackLimitBytes) {
        throw const FormatException(
          'This map exceeds the download limit. Choose a smaller region.',
        );
      }
      builder.add(chunk);
    }
    final bytes = builder.takeBytes();
    if (!_matchesImageHeader(bytes, type)) {
      throw const FormatException(
        'The provider returned an invalid image tile.',
      );
    }
    tiles[tileKey(coordinate)] = bytes;
    totalBytes += bytes.length;
    onProgress((
      completed: tiles.length,
      total: coordinates.length,
      bytes: totalBytes,
    ));
  }
  if (isCancelled()) throw const OfflineDownloadCancelled();
  return OfflinePack(
    id: 'pack_${DateTime.now().microsecondsSinceEpoch}',
    area: area,
    attribution: source.attribution,
    tiles: tiles,
  );
}

class OfflineDownloadCancelled implements Exception {
  const OfflineDownloadCancelled();
}

bool _matchesImageHeader(Uint8List bytes, String? contentType) {
  bool matches(int start, List<int> header) =>
      bytes.length >= start + header.length &&
      listEquals(bytes.sublist(start, start + header.length), header);
  return switch (contentType) {
    'image/png' => matches(0, const [137, 80, 78, 71, 13, 10, 26, 10]),
    'image/jpeg' => matches(0, const [255, 216, 255]),
    'image/webp' =>
      matches(0, const [82, 73, 70, 70]) && matches(8, const [87, 69, 66, 80]),
    _ => false,
  };
}

Box<dynamic> get offlinePacksBox => Hive.box<dynamic>(offlinePacksBoxName);
