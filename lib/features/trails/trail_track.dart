import 'dart:math' as math;

import 'package:latlong2/latlong.dart';
import 'package:xml/xml.dart';

class TrailPoint {
  const TrailPoint(this.position, this.elevation);
  final LatLng position;
  final double? elevation;
}

class TrailTrack {
  const TrailTrack({required this.segments, required this.originalGpx});
  final List<List<TrailPoint>> segments;
  final String originalGpx;

  double get distanceKm {
    var meters = 0.0;
    for (final segment in segments) {
      for (var index = 1; index < segment.length; index++) {
        meters += const Distance()(
          segment[index - 1].position,
          segment[index].position,
        );
      }
    }
    return meters / 1000;
  }

  double? get climbMeters {
    double? gain;
    for (final segment in segments) {
      for (var index = 1; index < segment.length; index++) {
        final previous = segment[index - 1].elevation;
        final current = segment[index].elevation;
        if (previous == null || current == null) continue;
        gain = (gain ?? 0) + math.max(0, current - previous);
      }
    }
    return gain;
  }

  factory TrailTrack.parse(String source) {
    if (source.length > 4000000 || source.toUpperCase().contains('<!DOCTYPE')) {
      throw const FormatException('Unsupported GPX file.');
    }
    final root = XmlDocument.parse(source).rootElement;
    if (root.name.local != 'gpx') {
      throw const FormatException('Expected a GPX file.');
    }
    final segments = <List<TrailPoint>>[];
    var count = 0;
    for (final element in root.descendants.whereType<XmlElement>()) {
      final kind = element.name.local;
      if (kind != 'trkseg' && kind != 'rte') continue;
      final pointType = kind == 'trkseg' ? 'trkpt' : 'rtept';
      final points = <TrailPoint>[];
      for (final point in element.childElements.where(
        (item) => item.name.local == pointType,
      )) {
        final latitude = double.tryParse(point.getAttribute('lat') ?? '');
        final longitude = double.tryParse(point.getAttribute('lon') ?? '');
        if (latitude == null ||
            !latitude.isFinite ||
            latitude.abs() > 90 ||
            longitude == null ||
            !longitude.isFinite ||
            longitude.abs() > 180) {
          throw const FormatException('GPX contains an invalid coordinate.');
        }
        final elevation = double.tryParse(
          point.childElements
                  .where((item) => item.name.local == 'ele')
                  .firstOrNull
                  ?.innerText ??
              '',
        );
        points.add(
          TrailPoint(
            LatLng(latitude, longitude),
            elevation?.isFinite == true ? elevation : null,
          ),
        );
        if (++count > 30000) {
          throw const FormatException('GPX has more than 30,000 points.');
        }
      }
      if (points.length > 1) segments.add(points);
    }
    if (segments.isEmpty) {
      throw const FormatException('GPX contains no route or track segments.');
    }
    return TrailTrack(segments: segments, originalGpx: source);
  }
}
