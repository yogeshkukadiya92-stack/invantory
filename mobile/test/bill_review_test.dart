import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/bill_review.dart';

void main() {
  testWidgets('Review shows rounded line tax and saves only on confirmation', (
    tester,
  ) async {
    int? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.push<int>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => BillReview(
                      lines: [
                        BillLine({
                          'name': 'Paper',
                          'selling_price': 12.35,
                          'unit': 'pc',
                          'gst_rate': 18,
                        }, 3),
                      ],
                      customer: 'Walk-in customer',
                      location: 'Store',
                      payment: 'upi',
                    ),
                  ),
                );
              },
              child: const Text('Review'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    expect(find.text('UPI payment · Store'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('₹6.67'), 160);
    expect(find.text('₹37.05'), findsOneWidget);
    expect(find.text('₹6.67'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(result, isNull);
    await tester.tap(find.text('Review'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Partially paid'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '44');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byType(TextFormField), '10.25');
    await tester.pump();
    expect(find.text('₹33.47'), findsOneWidget);
    await tester.tap(find.text('Save bill · ₹43.72'));
    await tester.pumpAndSettle();
    expect(result, 1025);
  });
}
