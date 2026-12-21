import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_buddy/core/widgets/sos_floating_button.dart';
import 'package:travel_buddy/features/emergency/emergency_screen.dart';
import 'package:travel_buddy/features/emergency/services/emergency_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Emergency Feature Tests', () {
    testWidgets('EmergencyService copyCoordinates sends formatted GPS coordinates to Clipboard', (tester) async {
      final List<MethodCall> log = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (MethodCall methodCall) async {
          if (methodCall.method == 'Clipboard.setData') {
            log.add(methodCall);
          }
          return null;
        },
      );

      await EmergencyService.copyCoordinates(30.7268, 78.4354);

      expect(log, hasLength(1));
      expect(log.single.method, 'Clipboard.setData');
      expect(log.single.arguments['text'], contains('30.7268° N, 78.4354° E'));
    });

    testWidgets('EmergencyScreen labels catalog coordinates and shows the national emergency number', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: EmergencyScreen(
            latitude: 30.7268,
            longitude: 78.4354,
            destinationName: 'Kedarkantha Peak',
          ),
        ),
      );

      // Verify Header
      expect(find.text('SOS Emergency Assistance'), findsOneWidget);

      expect(find.text('Kedarkantha Peak'), findsOneWidget);
      expect(find.text('Destination coordinates'), findsOneWidget);
      expect(find.text('30.7268° N, 78.4354° E'), findsOneWidget);
      expect(find.text('Copy coordinates'), findsOneWidget);
      expect(find.text('Share destination'), findsOneWidget);
      expect(find.text('Call 112'), findsOneWidget);
      expect(find.byType(SelectableText), findsOneWidget);
    });

    testWidgets('SosFloatingButton renders with danger icon', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            floatingActionButton: SosFloatingButton(),
          ),
        ),
      );

      expect(find.byType(SosFloatingButton), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    });
  });
}
