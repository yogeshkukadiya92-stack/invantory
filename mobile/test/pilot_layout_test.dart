import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/main.dart';

void main() {
  testWidgets(
    'Compact screen supports English demo checkout and live sign-in',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(const InventoryApp());
      await tester.tap(find.text('Open live inventory'));
      await tester.pumpAndSettle();
      expect(find.text('https://invantory.yogeshaihub.in'), findsOneWidget);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(find.byTooltip('Hide password'), findsOneWidget);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email and password'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create bill'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Add one').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('₹60 · Save bill'));
      await tester.pumpAndSettle();
      expect(find.text('DEMO-1 · ₹60'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
