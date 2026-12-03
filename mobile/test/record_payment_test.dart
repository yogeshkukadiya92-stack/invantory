import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/inventory_api.dart';
import 'package:inventory_mobile/record_payment.dart';

class PaymentFixture extends InventoryApi {
  PaymentFixture() : super(Uri.parse('https://example.invalid'));
  final requests = <DataRowMap>[];
  @override
  Future<dynamic> post(String endpoint, DataRowMap body) async {
    requests.add(Map<String, dynamic>.from(body['args']));
    throw Exception('Connection lost');
  }
}

void main() {
  testWidgets(
    'Payment validates balance and retries the same immutable request',
    (tester) async {
      final api = PaymentFixture();
      addTearDown(() => api.client.close());
      await tester.pumpWidget(
        MaterialApp(
          home: RecordPayment(
            api: api,
            sale: {
              'id': 'sale',
              'invoice_no': 'INV-1',
              'grand_total': 100,
              'paid_amount': 40,
            },
          ),
        ),
      );
      await tester.enterText(find.byType(TextFormField), '61');
      await tester.tap(find.text('Confirm payment received'));
      await tester.pumpAndSettle();
      expect(api.requests, isEmpty);
      await tester.enterText(find.byType(TextFormField), '25.50');
      await tester.tap(find.text('Confirm payment received'));
      await tester.pumpAndSettle();
      expect(find.text('Connection lost'), findsOneWidget);
      await tester.tap(find.text('Retry payment'));
      await tester.pumpAndSettle();
      expect(api.requests, hasLength(2));
      expect(api.requests[0], equals(api.requests[1]));
      expect(api.requests[0]['p_amount'], 25.5);
    },
  );
}
