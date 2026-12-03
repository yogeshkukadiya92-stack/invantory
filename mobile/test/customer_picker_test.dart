import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/customer_picker.dart';

void main() {
  testWidgets('Finds customers by name and formatted phone number', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CustomerPicker(
          customers: [
            {'name': 'Asha Patel', 'id': 'a', 'phone': '+91 99887-76655'},
            {'name': 'Ravi Shah', 'id': 'b', 'phone': null},
          ],
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'SHAH');
    await tester.pump();
    expect(find.text('Ravi Shah'), findsOneWidget);
    expect(find.text('Asha Patel'), findsNothing);
    await tester.enterText(find.byType(TextField), '9988776655');
    await tester.pump();
    expect(find.text('Asha Patel'), findsOneWidget);
    expect(find.text('Ravi Shah'), findsNothing);
    expect(find.text('Walk-in customer'), findsOneWidget);
  });
}
