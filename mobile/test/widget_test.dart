import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/main.dart';

void main() {
  testWidgets('Counter sale updates stock and bill history', (tester) async {
    await tester.pumpWidget(const InventoryApp());
    await tester.tap(find.text('Create bill'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add one').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('₹60 · Save bill'));
    await tester.pumpAndSettle();
    expect(find.text('DEMO-1 · ₹60'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check stock'));
    await tester.pumpAndSettle();
    expect(find.textContaining('11 pieces available'), findsOneWidget);
  });
}
