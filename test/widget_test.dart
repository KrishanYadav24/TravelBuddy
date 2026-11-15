import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:travel_buddy/main.dart';

void main() {
  testWidgets('Explore supports searching, saving, and comparing destinations', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1000, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: TravelBuddyApp()));
    await tester.pumpAndSettle();

    const first = 'Valley of Flowers Trek';
    const second = 'Kedarkantha Peak Trek';
    expect(find.text('TravelBuddy'), findsOneWidget);
    await tester.tap(find.byTooltip('Compare $first'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Compare $second'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compare (2/2)'));
    await tester.pumpAndSettle();
    expect(find.text('Compare destinations'), findsOneWidget);

    Navigator.of(tester.element(find.text('Compare destinations'))).pop();
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Kaziranga Assam');
    await tester.pumpAndSettle();
    expect(find.text('1 destination'), findsOneWidget);
    expect(find.text('Kaziranga National Park'), findsOneWidget);
    await tester.tap(find.byTooltip('Save Kaziranga National Park'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Remove Kaziranga National Park from saved'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'No matching location');
    await tester.pumpAndSettle();
    expect(find.text('No destinations match these filters.'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('20 destinations'), findsOneWidget);
  });
}
