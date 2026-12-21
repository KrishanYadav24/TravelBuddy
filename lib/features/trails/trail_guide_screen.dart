import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/destination_repository.dart';
import '../itinerary/planning/trip_exports.dart';
import 'trail_track.dart';

const trailsBoxName = 'saved_trail_tracks';

const _sourceGuides = {
  'dest_01': (
    publisher: 'Uttarakhand Tourism',
    url: 'https://uttarakhandtourism.gov.in/explore/valley-of-flowers',
    detail: 'The tourism board identifies July to September as the peak flowering period. Check with the park for access, permits, and any recent closures before you leave.',
  ),
  'dest_07': (
    publisher: 'Nagaon District, Government of Assam',
    url: 'https://nagaon.assam.gov.in/tourist-place-detail/220',
    detail: 'The district guide links to official safari booking. Check the booking page for current slots and park access.',
  ),
};

class TrailGuideScreen extends ConsumerStatefulWidget {
  const TrailGuideScreen({super.key, required this.destinationId});
  final String destinationId;

  @override
  ConsumerState<TrailGuideScreen> createState() => _TrailGuideState();
}

class _TrailGuideState extends ConsumerState<TrailGuideScreen> {
  TrailTrack? _track;
  bool _busy = false;
  Box<String> get _box => Hive.box<String>(trailsBoxName);

  @override
  void initState() {
    super.initState();
    if (Hive.isBoxOpen(trailsBoxName)) {
      final saved = _box.get(widget.destinationId);
      if (saved != null) {
        try {
          _track = TrailTrack.parse(saved);
        } on FormatException {
          _track = null;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = ref
        .watch(allDestinationsProvider)
        .value
        ?.where((item) => item.id == widget.destinationId)
        .firstOrNull;
    final guide = _sourceGuides[widget.destinationId];
    final track = _track;

    return Scaffold(
      appBar: AppBar(title: const Text('Trail guide')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 780),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                destination?.name ?? 'Saved trail',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              if (guide == null)
                const Text(
                  'Official permit and closure information is unavailable in the catalog for this destination.',
                )
              else
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          guide.publisher,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(guide.detail),
                        const Text(
                          'Source checked 21 December 2026. Current conditions can change.',
                        ),
                        TextButton.icon(
                          onPressed: () => launchUrl(
                            Uri.parse(guide.url),
                            mode: LaunchMode.externalApplication,
                          ),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open official source'),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  if (widget.destinationId == 'dest_01')
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new),
                      label: const Text('Find Valley of Flowers GPX'),
                      onPressed: () => launchUrl(
                        Uri.parse('https://www.treksandtrails.in/treks/valley-of-flowers/'),
                        mode: LaunchMode.externalApplication,
                      ),
                    ),
                  FilledButton.icon(
                    onPressed: _busy ? null : _import,
                    icon: const Icon(Icons.file_open_outlined),
                    label: const Text('Import GPX'),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Offline map'),
                    onPressed: () => context.push(
                      '/offline?destination=${Uri.encodeQueryComponent(widget.destinationId)}',
                    ),
                  ),
                  if (track != null) ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.share_outlined),
                      label: const Text('Share GPX'),
                      onPressed: () async {
                        try {
                          await shareTripFile(
                            context,
                            'trail.gpx',
                            'application/gpx+xml',
                            Uint8List.fromList(utf8.encode(track.originalGpx)),
                          );
                        } catch (_) {
                          if (mounted) _notify('Could not share the GPX file.');
                        }
                      },
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              await _box.delete(widget.destinationId);
                              if (mounted) setState(() => _track = null);
                            },
                      child: const Text('Remove saved track'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              if (track == null)
                const Text(
                  'Import a GPX track from your route provider to save it and view the track and elevation offline.',
                )
              else
                _TrackOverview(track: track),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _import() async {
    setState(() => _busy = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'GPX track',
            extensions: ['gpx'],
            uniformTypeIdentifiers: ['public.xml', 'public.data'],
            mimeTypes: ['application/gpx+xml', 'application/xml', 'text/xml'],
          ),
        ],
      );
      if (file == null) return;
      if (await file.length() > 4000000) {
        throw const FormatException('File is too large.');
      }
      final track = TrailTrack.parse(await file.readAsString());
      await _box.put(widget.destinationId, track.originalGpx);
      if (mounted) setState(() => _track = track);
    } catch (_) {
      if (mounted) {
        _notify(
          'Could not import this GPX track. Check the file and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notify(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
}

class _TrackOverview extends StatelessWidget {
  const _TrackOverview({required this.track});
  final TrailTrack track;

  @override
  Widget build(BuildContext context) {
    final positions = track.segments
        .expand((segment) => segment.map((point) => point.position))
        .toList();
    final elevations = track.segments
        .expand((segment) => segment.map((point) => point.elevation))
        .nonNulls
        .toList();
    final color = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Imported track',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(
          '${track.distanceKm.toStringAsFixed(1)} km'
          '${track.climbMeters == null ? '' : ' · ${track.climbMeters!.round()} m ascent'}',
        ),
        const Text(
          'This track was supplied by you. Check it against your route provider.',
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 240,
            child: FlutterMap(
              key: ObjectKey(track),
              options: MapOptions(
                backgroundColor: const Color(0xffe8eee7),
                initialCameraFit: CameraFit.coordinates(
                  coordinates: positions,
                  padding: const EdgeInsets.all(24),
                  maxZoom: 16,
                ),
              ),
              children: [
                PolylineLayer(
                  polylines: [
                    for (final segment in track.segments)
                      Polyline(
                        points: segment.map((point) => point.position).toList(),
                        strokeWidth: 3,
                        color: color,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (elevations.length > 1) ...[
          const SizedBox(height: 16),
          Text(
            'Elevation profile',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          Text(
            '${elevations.reduce(math.min).round()}–${elevations.reduce(math.max).round()} m',
          ),
          Semantics(
            label: 'Elevation profile from the samples in the GPX file',
            child: SizedBox(
              height: 80,
              child: CustomPaint(
                painter: _ElevationPainter(track.segments, color),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ElevationPainter extends CustomPainter {
  const _ElevationPainter(this.segments, this.color);
  final List<List<TrailPoint>> segments;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final elevations = segments
        .expand((segment) => segment.map((point) => point.elevation))
        .nonNulls
        .toList();
    if (elevations.length < 2) return;
    final low = elevations.reduce(math.min);
    final spread = math.max(1, elevations.reduce(math.max) - low);
    final samples = segments.fold(
      0,
      (total, segment) => total + segment.length,
    );
    final path = Path();
    var index = 0;
    for (final segment in segments) {
      var connected = false;
      for (final point in segment) {
        final x = size.width * index++ / (samples - 1);
        final elevation = point.elevation;
        if (elevation == null) {
          connected = false;
          continue;
        }
        final y =
            size.height - 5 - (size.height - 10) * (elevation - low) / spread;
        connected ? path.lineTo(x, y) : path.moveTo(x, y);
        connected = true;
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_ElevationPainter oldDelegate) =>
      oldDelegate.segments != segments || oldDelegate.color != color;
}
