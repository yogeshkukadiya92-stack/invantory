import 'inventory_api.dart';

enum StockFilter {
  all('All'),
  low('Low stock'),
  empty('Out of stock');

  const StockFilter(this.label);
  final String label;
  bool includes(DataRowMap row) {
    final qty = row['stock'] as num;
    return switch (this) {
      StockFilter.all => true,
      StockFilter.low => qty > 0 && qty <= (row['min_stock_level'] ?? 0),
      StockFilter.empty => qty <= 0,
    };
  }
}

// Products without a movement at this location have no location_stock row.
List<DataRowMap> locationInventory(
  List<DataRowMap> products,
  List<DataRowMap> balances,
) {
  final byId = {for (final row in balances) row['product_id']: row['stock']};
  return [
    for (final product in products)
      {
        ...product,
        'product_id': product['id'],
        'stock': byId[product['id']] ?? 0,
      },
  ];
}
