import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../core/widgets/debug_navigation_drawer.dart';
import '../../models/destination.dart';
import '../../services/destination_repository.dart';
import '../trails/trail_guide_screen.dart';
import '../trails/trail_track.dart';
import 'offline_packs.dart';

class OfflineScreen extends ConsumerStatefulWidget {
  const OfflineScreen({super.key, this.destinationId});
  final String? destinationId;

  @override
  ConsumerState<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends ConsumerState<OfflineScreen> {
  static const _url = String.fromEnvironment('OFFLINE_TILE_URL');
  static const _attribution = String.fromEnvironment(
    'OFFLINE_TILE_ATTRIBUTION',
  );
  final _http = http.Client();
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _lat = TextEditingController();
  final _lng = TextEditingController();
  int _radius = 3;
  String? _selected;
  bool _seeded = false;
  Completer<void>? _cancellation;
  OfflineProgress? _progress;
  String? _error;

  OfflineTileSource? get _source {
    try {
      return OfflineTileSource(_url, _attribution);
    } on FormatException {
      return null;
    }
  }

  @override
  void dispose() {
    _cancel();
    _http.close();
    _name.dispose();
    _lat.dispose();
    _lng.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destinations =
        ref.watch(allDestinationsProvider).value ?? <Destination>[];
    if (!_seeded && widget.destinationId != null) {
      final initial = destinations
          .where((item) => item.id == widget.destinationId)
          .firstOrNull;
      if (initial != null) {
        _seeded = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _select(initial));
        });
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Offline maps')),
      endDrawer: const DebugNavigationDrawer(),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 740),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Saved regions',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              if (Hive.isBoxOpen(offlinePacksBoxName))
                ValueListenableBuilder(
                  valueListenable: offlinePacksBox.listenable(),
                  builder: (context, box, _) {
                    if (box.isEmpty) {
                      return const Text('No regions downloaded.');
                    }
                    return Column(
                      children: [
                        for (final key in box.keys.whereType<String>())
                          _savedRegion(key),
                      ],
                    );
                  },
                ),
              const SizedBox(height: 20),
              Text(
                'Download a region',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (_source == null)
                const Text(
                  'Map downloads need a configured provider that permits offline storage. Saved maps can still be opened.',
                )
              else
                Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String?>(
                        key: ValueKey(_selected),
                        initialValue: _selected,
                        decoration: const InputDecoration(
                          labelText: 'Region center',
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: null,
                            child: Text('Enter coordinates'),
                          ),
                          for (final destination in destinations)
                            DropdownMenuItem(
                              value: destination.id,
                              child: Text(
                                destination.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        isExpanded: true,
                        onChanged: _cancellation != null
                            ? null
                            : (id) => setState(() {
                                _seeded = true;
                                _select(
                                  destinations
                                      .where(
                                        (destination) => destination.id == id,
                                      )
                                      .firstOrNull,
                                );
                              }),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _name,
                        maxLength: 60,
                        enabled: _cancellation == null,
                        decoration: const InputDecoration(
                          labelText: 'Region name',
                          counterText: '',
                        ),
                        validator: (value) => value?.trim().isNotEmpty == true
                            ? null
                            : 'Enter a name',
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: _coord(_lat, 'Latitude', 84)),
                          const SizedBox(width: 8),
                          Expanded(child: _coord(_lng, 'Longitude', 179.9)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int>(
                        initialValue: _radius,
                        decoration: const InputDecoration(
                          labelText: 'Region radius',
                        ),
                        items: [
                          for (final radius in [3, 6, 12])
                            DropdownMenuItem(
                              value: radius,
                              child: Text('$radius km'),
                            ),
                        ],
                        onChanged: _cancellation != null
                            ? null
                            : (radius) => setState(() => _radius = radius!),
                      ),
                      const SizedBox(height: 8),
                      if (_tileCount case final count?)
                        Text(
                          '$count tiles · zoom $minOfflineZoom–$maxOfflineZoom. Size depends on the provider.',
                        ),
                      if (_progress case final progress?) ...[
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: progress.completed / progress.total,
                        ),
                        Text(
                          '${progress.completed} of ${progress.total} tiles · ${_size(progress.bytes)} received',
                        ),
                      ],
                      if (_error case final error?)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(error),
                        ),
                      const SizedBox(height: 10),
                      if (_cancellation == null)
                        FilledButton.icon(
                          onPressed: _download,
                          icon: const Icon(Icons.download_outlined),
                          label: const Text('Download region'),
                        )
                      else
                        OutlinedButton(
                          onPressed: _cancel,
                          child: const Text('Cancel download'),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _select(Destination? destination) {
    _selected = destination?.id;
    _name.text = destination?.name ?? '';
    _lat.text = destination?.lat.toString() ?? '';
    _lng.text = destination?.lng.toString() ?? '';
  }

  Widget _coord(TextEditingController controller, String label, double limit) =>
      TextFormField(
        controller: controller,
        enabled: _cancellation == null,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
          signed: true,
        ),
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
        validator: (value) {
          final number = double.tryParse(value ?? '');
          return number != null && number.isFinite && number.abs() <= limit
              ? null
              : 'Enter valid $label';
        },
      );

  OfflineArea get _area => OfflineArea(
    name: _name.text.trim(),
    center: LatLng(double.parse(_lat.text), double.parse(_lng.text)),
    radiusKm: _radius,
    destinationId: _selected,
  );

  int? get _tileCount {
    try {
      return _area.tiles.length;
    } on FormatException {
      return null;
    }
  }

  Future<void> _download() async {
    final source = _source;
    if (source == null || !_form.currentState!.validate()) return;
    final cancellation = Completer<void>();
    setState(() {
      _cancellation = cancellation;
      _error = null;
    });
    try {
      final pack = await downloadOfflinePack(
        area: _area,
        source: source,
        client: _http,
        cancelled: cancellation.future,
        isCancelled: () => cancellation.isCompleted,
        onProgress: (progress) {
          if (mounted) setState(() => _progress = progress);
        },
      );
      final stored = offlinePacksBox.values.whereType<Map>().fold<int>(
        0,
        (total, map) => total + (map['bytes'] as int? ?? 0),
      );
      if (stored + pack.bytes > 100 * 1024 * 1024) {
        throw const FormatException(
          'Delete a saved region to free storage before downloading.',
        );
      }
      await offlinePacksBox.put(pack.id, pack.toMap());
    } on FormatException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted && !cancellation.isCompleted) {
        setState(
          () => _error =
              'Download failed. Check the provider and connection, then retry.',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _cancellation = null;
          _progress = null;
        });
      }
    }
  }

  void _cancel() {
    final cancellation = _cancellation;
    if (cancellation != null && !cancellation.isCompleted) {
      cancellation.complete();
    }
  }

  Widget _savedRegion(String key) {
    final raw = offlinePacksBox.get(key) as Map;
    return ListTile(
      leading: const Icon(Icons.map_outlined),
      title: Text(raw['name'] as String),
      subtitle: Text(
        '${_size(raw['bytes'] as int)} · ${raw['radius']} km radius',
      ),
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => _SavedMap(pack: OfflinePack.fromMap(key, raw)),
        ),
      ),
      trailing: IconButton(
        tooltip: 'Delete ${raw['name']}',
        icon: const Icon(Icons.delete_outline),
        onPressed: () async {
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: Text('Delete ${raw['name']}?'),
              content: const Text(
                'This download will be removed from this device.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Delete'),
                ),
              ],
            ),
          );
          if (confirmed == true) await offlinePacksBox.delete(key);
        },
      ),
    );
  }

  String _size(int bytes) => bytes < 1024 * 1024
      ? '${(bytes / 1024).toStringAsFixed(1)} KB'
      : '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';
}

class _SavedMap extends StatelessWidget {
  const _SavedMap({required this.pack});
  final OfflinePack pack;

  TrailTrack? _savedTrack() {
    final id = pack.area.destinationId;
    if (id == null || id.isEmpty || !Hive.isBoxOpen(trailsBoxName)) return null;
    final source = Hive.box<String>(trailsBoxName).get(id);
    return source == null ? null : TrailTrack.parse(source);
  }

  @override
  Widget build(BuildContext context) {
    final track = _savedTrack();
    return Scaffold(
      appBar: AppBar(title: Text(pack.area.name)),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: pack.area.center,
          initialZoom: 12,
          minZoom: minOfflineZoom.toDouble(),
          maxZoom: maxOfflineZoom.toDouble() + 1,
          cameraConstraint: CameraConstraint.containCenter(
            bounds: LatLngBounds(pack.area.southWest, pack.area.northEast),
          ),
        ),
        children: [
          TileLayer(
            tileProvider: _SavedTileProvider(pack.tiles),
            maxNativeZoom: maxOfflineZoom,
            minNativeZoom: minOfflineZoom,
          ),
          if (track != null)
            PolylineLayer(
              polylines: [
                for (final segment in track.segments)
                  Polyline(
                    points: segment.map((point) => point.position).toList(),
                    strokeWidth: 3,
                    color: Theme.of(context).colorScheme.primary,
                  ),
              ],
            ),
          SimpleAttributionWidget(source: Text(pack.attribution)),
        ],
      ),
    );
  }
}

class _SavedTileProvider extends TileProvider {
  _SavedTileProvider(this.tiles);
  final Map<String, Uint8List> tiles;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(
        tiles[tileKey((
              z: coordinates.z,
              x: coordinates.x,
              y: coordinates.y,
            ))] ??
            TileProvider.transparentImage,
      );
}
