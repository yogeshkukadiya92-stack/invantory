import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/location_inventory.dart';

void main() {
  test('Location filters include missing movements and fractional stock at the minimum', () {
    final rows = locationInventory(
      [
        for (final id in ['low', 'empty', 'healthy', 'negative'])
          {'id': id, 'min_stock_level': 1.5},
      ],
      [
        {'product_id': 'low', 'stock': 1.5},
        {'product_id': 'healthy', 'stock': 2},
        {'product_id': 'negative', 'stock': -1},
      ],
    );
    expect(rows.where(StockFilter.all.includes).length, 4);
    expect(rows.where(StockFilter.low.includes).single['product_id'], 'low');
    expect(rows.where(StockFilter.empty.includes).map((r) => r['product_id']), [
      'empty',
      'negative',
    ]);
    expect(rows[1]['stock'], 0);
  });
}
