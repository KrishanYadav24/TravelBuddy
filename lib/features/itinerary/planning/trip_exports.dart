import 'dart:convert';

import 'package:file_selector/file_selector.dart' show getSaveLocation;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pdf;
import 'package:share_plus/share_plus.dart';

import '../../../models/destination.dart';
import '../../../models/itinerary.dart';

String calendarForTrip(Itinerary trip, Map<String, Destination> destinations) {
  String stamp(DateTime date) {
    final time = date
        .toUtc()
        .toIso8601String()
        .split('.')
        .first
        .replaceAll(RegExp('[-:]'), '');
    return '${time}Z';
  }

  String dateOnly(DateTime date) => [
    date.year.toString().padLeft(4, '0'),
    date.month.toString().padLeft(2, '0'),
    date.day.toString().padLeft(2, '0'),
  ].join();
  String escape(String text) => text
      .replaceAll(r'\', r'\\')
      .replaceAll(RegExp(r'\r\n|\r|\n'), r'\n')
      .replaceAll(',', r'\,')
      .replaceAll(';', r'\;');

  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//TravelBuddy//Trip Plan//EN',
    'CALSCALE:GREGORIAN',
  ];
  final generated = stamp(DateTime.now());
  for (final stop in trip.stops) {
    final plan = trip.plan.stopPlans[stop.destinationId];
    final day = stop.plannedDate;
    if (plan?.start == null && day == null) continue;
    final name = destinations[stop.destinationId]?.name ?? stop.destinationId;
    lines.addAll([
      'BEGIN:VEVENT',
      'UID:${escape(trip.id)}-${escape(stop.destinationId)}@travelbuddy',
      'DTSTAMP:$generated',
      if (plan?.start case final start?) ...[
        'DTSTART:${stamp(start)}',
        'DTEND:${stamp(plan!.end!)}',
      ] else
        'DTSTART;VALUE=DATE:${dateOnly(day!)}',
      'SUMMARY:${escape(name)}',
      'DESCRIPTION:${escape(plan?.note ?? '')}',
      'END:VEVENT',
    ]);
  }
  lines.add('END:VCALENDAR');
  return '${lines.map(_foldCalendarLine).join('\r\n')}\r\n';
}

String _foldCalendarLine(String line) {
  final output = StringBuffer();
  var used = 0;
  for (final codePoint in line.runes) {
    final char = String.fromCharCode(codePoint);
    final size = utf8.encode(char).length;
    if (used + size > 75) {
      output.write('\r\n ');
      used = 1;
    }
    output.write(char);
    used += size;
  }
  return output.toString();
}

Future<Uint8List> pdfForTrip(
  Itinerary trip,
  Map<String, Destination> destinations,
  String Function(DateTime) formatDate,
  String Function(DateTime) formatTime,
) async {
  final regular = pdf.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Regular.ttf'),
  );
  final bold = pdf.Font.ttf(
    await rootBundle.load('assets/fonts/Inter-Medium.ttf'),
  );
  final document = pdf.Document();
  document.addPage(
    pdf.MultiPage(
      theme: pdf.ThemeData.withFont(base: regular, bold: bold),
      build: (_) => [
        pdf.Header(level: 0, text: trip.name),
        if (trip.plan.meetingPoint.isNotEmpty)
          pdf.Paragraph(text: 'Meeting point\n${trip.plan.meetingPoint}'),
        if (trip.plan.bookingReferences.isNotEmpty)
          pdf.Paragraph(
            text: 'Booking references\n${trip.plan.bookingReferences}',
          ),
        if (trip.plan.notes.isNotEmpty) pdf.Paragraph(text: trip.plan.notes),
        for (final stop in trip.stops) ...[
          pdf.Header(
            level: 2,
            text: destinations[stop.destinationId]?.name ?? stop.destinationId,
          ),
          if (trip.plan.stopPlans[stop.destinationId]?.start case final start?)
            pdf.Paragraph(text: '${formatDate(start)} · ${formatTime(start)}')
          else if (stop.plannedDate case final day?)
            pdf.Paragraph(text: formatDate(day)),
          if (trip.plan.stopPlans[stop.destinationId]?.note case final note?
              when note.isNotEmpty)
            pdf.Paragraph(text: note),
        ],
      ],
    ),
  );
  return document.save();
}

Future<void> shareTripFile(
  BuildContext context,
  String name,
  String mime,
  Uint8List bytes,
) async {
  if (!kIsWeb &&
      {
        TargetPlatform.linux,
        TargetPlatform.windows,
      }.contains(defaultTargetPlatform)) {
    final location = await getSaveLocation(suggestedName: name);
    if (location != null) {
      await XFile.fromData(
        bytes,
        mimeType: mime,
        name: name,
      ).saveTo(location.path);
    }
    return;
  }
  final box = context.findRenderObject();
  final origin = box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mime)],
      fileNameOverrides: [name],
      sharePositionOrigin: origin,
      downloadFallbackEnabled: true,
    ),
  );
}
