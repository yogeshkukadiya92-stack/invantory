import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/inventory_api.dart';
import 'package:inventory_mobile/stock_operations.dart';
import 'package:inventory_mobile/bill_details.dart';

class StockFixture extends InventoryApi {
  StockFixture() : super(Uri.parse('https://example.invalid'));
  DataRowMap? submitted;
  @override
  Future<List<DataRowMap>> rows(
    String table, {
    List<DataRowMap> filters = const [],
    List<DataRowMap> orders = const [],
    int? limit,
  }) async => switch (table) {
    'sale_items' => [
      {
        'id': 'line',
        'product_name': 'Paper',
        'quantity': 3,
        'unit': 'kg',
        'price': 20,
        'line_total': 60,
      },
    ],
    'suppliers' => [
      {'id': 'vendor', 'name': 'Paper House'},
    ],
    'purchase_orders' => [
      {
        'id': 'po',
        'po_no': 'PO-42',
        'status': 'ordered',
        'total': 30,
        'supplier_id': 'vendor',
      },
      {'id': 'old', 'po_no': 'PO-41', 'status': 'received', 'total': 20},
    ],
    'purchase_order_items' => [
      {'product_name': 'Paper', 'quantity': 1.5, 'unit': 'kg', 'cost': 20},
    ],
    'sales' => [
      {
        'id': 'sale',
        'invoice_no': 'INV-1',
        'subtotal': 60,
        'grand_total': 60,
        'paid_amount': 25,
      },
    ],
    'sale_returns' => [
      {'return_no': 'CN-1', 'total': 30},
    ],
    'sale_return_items' => [
      {'sale_item_id': 'line', 'quantity': 1.5},
    ],
    'current_stock' => [
      {
        'product_id': 'paper',
        'name': 'Paper',
        'purchase_price': 20,
        'unit': 'kg',
      },
    ],
    _ => [],
  };
  @override
  Future<dynamic> post(String endpoint, DataRowMap body) async {
    submitted = body;
    return {'return_no': 'CN-1', 'po_no': 'PO-1', 'total': 30};
  }
}

void main() {
  testWidgets(
    'Invoice shows original balance and separate credit note, then opens returns',
    (tester) async {
      final api = StockFixture();
      addTearDown(() => api.client.close());
      await tester.pumpWidget(
        MaterialApp(
          home: BillDetails(
            api: api,
            sale: {'id': 'sale', 'invoice_no': 'INV-1'},
            location: 'store',
            locationName: 'Store',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('₹35.00'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Return items'), 150);
      expect(find.text('CN-1'), findsOneWidget);
      await tester.drag(find.byType(ListView).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Return items'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Returnable · 1.5'), findsOneWidget);
    },
  );
  testWidgets('Review outstanding delivery and confirm receipt once', (
    tester,
  ) async {
    final api = StockFixture();
    addTearDown(() => api.client.close());
    await tester.pumpWidget(
      MaterialApp(
        home: StockOperations(
          api: api,
          location: 'store',
          locationName: 'Store',
          mode: 'orders',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Awaiting delivery'));
    await tester.pumpAndSettle();
    expect(find.text('PO-41'), findsNothing);
    await tester.enterText(find.byType(TextField), 'house');
    await tester.pumpAndSettle();
    await tester.tap(find.text('PO-42'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('1.5 kg × ₹20'), findsOneWidget);
    expect(api.submitted, isNull);
    await tester.tap(find.text('Confirm receipt'));
    await tester.pumpAndSettle();
    expect(api.submitted?['args'], {'p_po_id': 'po', 'p_location_id': 'store'});
    expect(find.text('No matching orders'), findsOneWidget);
  });
  for (final purchase in [true, false]) {
    testWidgets(
      purchase
          ? 'Order without receipt keeps stock unchanged in the request'
          : 'Partial return respects earlier returns',
      (tester) async {
        final api = StockFixture();
        addTearDown(() => api.client.close());
        await tester.pumpWidget(
          MaterialApp(
            home: StockOperations(
              api: api,
              location: 'store',
              locationName: 'Store',
              mode: purchase ? 'purchase' : 'return',

              sale: {'id': 'sale', 'invoice_no': 'INV-1'},
            ),
          ),
        );
        await tester.pumpAndSettle();
        if (purchase) await tester.tap(find.byType(Switch));
        await tester.tap(find.text('Selected (0)'));
        await tester.pumpAndSettle();
        expect(find.text('Paper'), findsNothing);
        await tester.tap(find.text('All items'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Paper'));
        await tester.tap(find.text('Paper'));
        await tester.pumpAndSettle();
        final quantity = find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextFormField),
            )
            .first;
        if (!purchase) {
          await tester.enterText(quantity, '2');
          await tester.tap(find.text('Apply'));
          await tester.pumpAndSettle();
          expect(find.text('Check quantity and cost'), findsOneWidget);
        }
        await tester.enterText(quantity, '1.5');
        await tester.tap(find.text('Apply'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Selected (1)'));
        await tester.pumpAndSettle();
        expect(find.text('Selected · 1.5 kg'), findsOneWidget);
        await tester.tap(
          find.textContaining(purchase ? 'Save purchase' : 'Save return'),
        );
        await tester.pumpAndSettle();
        final args = api.submitted!['args'];
        expect(args['p_items'].single['quantity'], 1.5);
        if (purchase) {
          expect(args['p_receive_now'], false);
          expect(args['p_items'].single['cost'], 20);
        } else {
          expect(args['p_items'].single['sale_item_id'], 'line');
        }
      },
    );
  }
}
