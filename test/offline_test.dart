import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:travel_buddy/features/offline/offline_packs.dart';

void main() {
  const area = OfflineArea(
    name: 'Valley',
    center: LatLng(30.728, 79.6053),
    radiusKm: 3,
  );
  final source = OfflineTileSource(
    'https://maps.example.org/{z}/{x}/{y}.png',
    'Example',
  );

  test('plans unique tiles for the configured zoom range', () {
    final tiles = area.tiles;
    expect(tiles.map(tileKey).toSet().length, tiles.length);
    expect(tiles.map((tile) => tile.z).toSet(), {10, 11, 12, 13});
    expect(tiles.length, lessThan(maxOfflineTiles));
  });

  test('rejects bulk downloads from OpenStreetMap public tile hosts', () {
    expect(
      () => OfflineTileSource(
        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        'OSM',
      ),
      throwsFormatException,
    );
  });

  test(
    'downloads raster tiles and can restore the result without a client',
    () async {
      final cancel = Completer<void>();
      final progress = <OfflineProgress>[];
      final tile = TileProvider.transparentImage;
      final client = MockClient((request) async {
        expect(request.url.host, 'maps.example.org');
        return http.Response.bytes(
          tile,
          200,
          headers: {'content-type': 'image/png'},
        );
      });
      addTearDown(client.close);
      final pack = await downloadOfflinePack(
        area: area,
        source: source,
        client: client,
        cancelled: cancel.future,
        isCancelled: () => cancel.isCompleted,
        onProgress: progress.add,
      );
      final restored = OfflinePack.fromMap(pack.id, pack.toMap());
      expect(progress.last.completed, area.tiles.length);
      expect(restored.bytes, area.tiles.length * tile.length);
      expect(restored.tiles[tileKey(area.tiles.first)], tile);
    },
  );

  test('stops at cancel and rejects a provider error response', () async {
    final cancel = Completer<void>();
    final client = MockClient((_) async => http.Response('Forbidden', 403));
    addTearDown(client.close);
    Future<OfflinePack> download() => downloadOfflinePack(
      area: area,
      source: source,
      client: client,
      cancelled: cancel.future,
      isCancelled: () => cancel.isCompleted,
      onProgress: (_) {},
    );
    await expectLater(download(), throwsFormatException);
    cancel.complete();
    await expectLater(download(), throwsA(isA<OfflineDownloadCancelled>()));
  });
}
