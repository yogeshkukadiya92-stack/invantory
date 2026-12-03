import 'package:flutter/material.dart';

import 'inventory_api.dart';
import 'counter_design.dart';
import 'scan_barcode.dart';

class StockOperations extends StatefulWidget {
  const StockOperations({
    super.key,
    required this.api,
    required this.location,
    required this.locationName,
    required this.mode,
    this.sale,
    this.product,
  });
  final InventoryApi api;
  final String location, locationName, mode;
  final DataRowMap? sale, product;
  @override
  State<StockOperations> createState() => _StockOperationsState();
}

class _StockOperationsState extends State<StockOperations> {
  List<DataRowMap> rows = [], suppliers = [], orders = [];
  final quantities = <String, double>{}, costs = <String, double>{};
  final note = TextEditingController();
  bool selectedOnly = false, awaitingOnly = false;
  final supplierNames = <String, String>{};
  String query = '', error = '', notice = '';
  String? supplier;
  bool busy = true, ready = false, receive = true;
  String get mode => widget.mode;
  bool get purchase => mode == 'purchase';
  String id(DataRowMap row) => row[purchase ? 'product_id' : 'id'].toString();
  DataRowMap eq(String key, dynamic value) => {
    'column': key,
    'op': 'eq',
    'value': value,
  };
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      if (purchase) {
        rows = await widget.api.rows(
          'current_stock',
          filters: [eq('is_active', true)],
          orders: [
            {'column': 'name', 'ascending': true},
          ],
        );
        suppliers = await widget.api.rows(
          'suppliers',
          orders: [
            {'column': 'name', 'ascending': true},
          ],
        );
      } else if (mode == 'orders') {
        orders = await widget.api.rows(
          'purchase_orders',
          orders: [
            {'column': 'created_at', 'ascending': false},
          ],
        );
        for (final row in await widget.api.rows('suppliers')) {
          supplierNames[row['id'].toString()] = row['name'].toString();
        }
      } else if (mode == 'return') {
        rows = await widget.api.rows(
          'sale_items',
          filters: [eq('sale_id', widget.sale!['id'])],
        );
        final previous = rows.isEmpty
            ? <DataRowMap>[]
            : await widget.api.rows(
                'sale_return_items',
                filters: [
                  {
                    'column': 'sale_item_id',
                    'op': 'in',
                    'value': rows.map((r) => r['id']).toList(),
                  },
                ],
              );
        for (final r in rows) {
          final returned = previous
              .where((v) => v['sale_item_id'] == r['id'])
              .fold<num>(0, (a, v) => a + v['quantity']);
          r['remaining'] = double.parse(
            ((r['quantity'] as num) - returned).toStringAsFixed(6),
          );
        }
      } else if (mode == 'low') {
        rows = await widget.api.rows('low_stock');
      } else {
        rows = await widget.api.rows(
          'batch_stock',
          filters: [
            eq('location_id', widget.location),
            eq('product_id', widget.product!['product_id']),
          ],
        );
      }
      ready = true;
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> edit(DataRowMap row) async {
    final key = id(row);
    final price = costs[key] ?? (row['purchase_price'] as num? ?? 0).toDouble();
    var q = quantities[key]?.toString() ?? '',
        c = price.toString(),
        warning = '';
    final result = await showDialog<List<double>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, update) => AlertDialog(
          title: Text(row[purchase ? 'name' : 'product_name']),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!purchase)
                  Text('Returnable · ${row['remaining']} ${row['unit']}'),
                TextFormField(
                  initialValue: q,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(labelText: 'Quantity'),
                  onChanged: (v) => q = v,
                ),
                if (purchase)
                  TextFormField(
                    initialValue: c,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(labelText: 'Unit cost (₹)'),
                    onChanged: (v) => c = v,
                  ),
                if (warning.isNotEmpty) Text(warning),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final qty = double.tryParse(q), cost = double.tryParse(c);
                if (qty == null ||
                    !qty.isFinite ||
                    qty < 0 ||
                    (!purchase && qty > row['remaining']) ||
                    cost == null ||
                    !cost.isFinite ||
                    cost < 0) {
                  update(() => warning = 'Check quantity and cost');
                  return;
                }
                Navigator.pop(ctx, [qty, cost]);
              },
              child: Text('Apply'),
            ),
          ],
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        if (result[0] == 0) {
          quantities.remove(key);
          costs.remove(key);
        } else {
          quantities[key] = result[0];
          costs[key] = result[1];
        }
      });
    }
  }

  Future<void> reviewOrder(DataRowMap order) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    bool receiveOrder = false;
    try {
      final items = await widget.api.rows(
        'purchase_order_items',
        filters: [eq('po_id', order['id'])],
      );
      if (!mounted) return;
      receiveOrder =
          await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: Text(order['po_no']),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      supplierNames[order['supplier_id']] ??
                          'Unspecified supplier',
                    ),
                    const Divider(),
                    if (items.isEmpty) const Text('No items found.'),
                    for (final item in items)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(item['product_name']),
                        subtitle: Text(
                          '${item['quantity']} ${item['unit']} × ₹${item['cost']}',
                        ),
                      ),
                    Text('Order total · ₹${order['total']}'),
                    if (order['status'] == 'ordered')
                      Text('Receive all items at ${widget.locationName}'),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Close'),
                ),
                if (order['status'] == 'ordered' && items.isNotEmpty)
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: const Text('Confirm receipt'),
                  ),
              ],
            ),
          ) ??
          false;
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
    if (receiveOrder && mounted) await save(order: order);
  }

  Future<void> save({DataRowMap? order}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      final String name;
      final DataRowMap args;
      if (order != null) {
        name = 'receive_purchase_order';
        args = {'p_po_id': order['id'], 'p_location_id': widget.location};
      } else if (purchase) {
        name = 'create_purchase_order';
        args = {
          'p_supplier_id': supplier,
          'p_receive_now': receive,
          'p_location_id': receive ? widget.location : null,
          'p_note': note.text.trim(),
          'p_items': quantities.entries
              .map(
                (e) => {
                  'product_id': e.key,
                  'quantity': e.value,
                  'cost': costs[e.key],
                },
              )
              .toList(),
        };
      } else {
        name = 'create_sale_return';
        args = {
          'p_sale_id': widget.sale!['id'],
          'p_reason': note.text.trim(),
          'p_items': quantities.entries
              .map((e) => {'sale_item_id': e.key, 'quantity': e.value})
              .toList(),
        };
      }
      final result = await widget.api.post('rpc', {'name': name, 'args': args});
      if (!mounted) return;
      if (order != null) {
        order['status'] = 'received';
        notice = '${order['po_no']} · Received';
      } else {
        Navigator.pop(
          context,
          '${result[purchase ? 'po_no' : 'return_no']} · ₹${result['total']}',
        );
      }
    } catch (e) {
      error = e.toString();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = switch (mode) {
      'purchase' => 'Record purchase',
      'orders' => 'Purchase history',
      'low' => 'Low stock · all locations',
      'return' => widget.sale!['invoice_no'].toString(),
      _ => widget.product!['name'].toString(),
    };
    final form = purchase || mode == 'return';
    final visibleRows = rows.where((r) {
      if (selectedOnly && !quantities.containsKey(id(r))) return false;
      return [
        purchase ? 'name' : 'product_name',
        'sku',
        'barcode',
      ].any((k) => (r[k] ?? '').toString().toLowerCase().contains(query));
    });
    final matchingOrders = orders
        .where(
          (order) =>
              (!awaitingOnly || order['status'] == 'ordered') &&
              [order['po_no'], supplierNames[order['supplier_id']]].any(
                (value) =>
                    (value ?? '').toString().toLowerCase().contains(query),
              ),
        )
        .toList();
    final total = quantities.entries.fold<double>(
      0,
      (sum, e) => sum + (e.value * (costs[e.key] ?? 0) * 100).round() / 100,
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (busy) const LinearProgressIndicator(),
            if (error.isNotEmpty) Text(error),
            if (!ready && !busy)
              TextButton(
                onPressed: () {
                  setState(() {
                    busy = true;
                    error = '';
                  });
                  load();
                },
                child: Text('Retry'),
              ),
            if (notice.isNotEmpty) Text(notice),
            if (ready) ...[
              if (purchase) ...[
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: InputDecoration(labelText: 'Supplier'),
                  items: [
                    DropdownMenuItem(value: '', child: Text('Unspecified')),
                    for (final s in suppliers)
                      DropdownMenuItem(
                        value: s['id'].toString(),
                        child: Text(s['name']),
                      ),
                  ],
                  onChanged: busy
                      ? null
                      : (v) => setState(() => supplier = v == '' ? null : v),
                ),
                SwitchListTile(
                  title: Text('Goods received'),
                  subtitle: Text(
                    receive
                        ? 'Add to stock at ${widget.locationName}'
                        : 'Keep on order until delivery',
                  ),
                  value: receive,
                  onChanged: busy ? null : (v) => setState(() => receive = v),
                ),
                TextField(
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      tooltip: 'Scan barcode',
                      onPressed: busy
                          ? null
                          : () async {
                              final code = await scanBarcode(
                                context,
                                'Scan barcode',
                                manualLabel: 'Search manually',
                                cameraUnavailable: 'Camera unavailable. Search by product name or barcode.',
                              );
                              if (!mounted || code == null) return;
                              final product = rows
                                  .where((r) => r['barcode'] == code)
                                  .firstOrNull;
                              if (product == null) {
                                setState(() => error = 'Barcode not found');
                                return;
                              }
                              await edit(product);
                            },
                    ),
                    labelText: 'Find product by name, SKU or barcode',
                  ),
                  onChanged: (v) =>
                      setState(() => query = v.trim().toLowerCase()),
                ),
              ],
              if (form) ...[
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notes_outlined),
                  title: Text(purchase ? 'Purchase note' : 'Return reason'),
                  children: [
                    TextField(
                      controller: note,
                      decoration: const InputDecoration(
                        labelText: 'Optional note',
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All items'),
                      selected: !selectedOnly,
                      onSelected: (_) => setState(() => selectedOnly = false),
                    ),
                    ChoiceChip(
                      label: Text('Selected (${quantities.length})'),
                      selected: selectedOnly,
                      onSelected: (_) => setState(() => selectedOnly = true),
                    ),
                  ],
                ),
                if (visibleRows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      selectedOnly
                          ? 'No selected items match this view.'
                          : query.isEmpty
                          ? 'No items available.'
                          : 'No matching products.',
                    ),
                  ),
                for (final r in visibleRows)
                  Card(
                    color: quantities.containsKey(id(r))
                        ? const Color(0xffe1ebf5)
                        : Colors.white,
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      title: Text(
                        r[purchase ? 'name' : 'product_name'],
                        style: const TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            purchase
                                ? '₹${costs[id(r)] ?? r['purchase_price'] ?? 0} / ${r['unit']}'
                                : 'Returnable · ${r['remaining']} ${r['unit']}',
                          ),
                          if (quantities.containsKey(id(r)))
                            Text(
                              'Selected · ${quantities[id(r)]} ${r['unit']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                      trailing: Icon(
                        quantities.containsKey(id(r))
                            ? Icons.edit_outlined
                            : Icons.add_circle_outline,
                      ),
                      enabled: !busy && (purchase || r['remaining'] > 0),
                      onTap: () => edit(r),
                    ),
                  ),
              ],
              if (!form && mode != 'orders' && rows.isEmpty && orders.isEmpty)
                const Text('No records'),
              if (mode == 'low')
                for (final r in rows)
                  ListTile(
                    title: Text(r['name']),
                    subtitle: Text('Minimum · ${r['min_stock_level']}'),
                    trailing: Text('${r['stock']} ${r['unit']}'),
                  ),
              if (mode == 'batches')
                for (final r in rows)
                  ListTile(
                    title: Text('${r['batch_no']} · ${r['location_name']}'),
                    subtitle: Text('Expiry · ${r['expiry_date'] ?? "—"}'),
                    trailing: Text('${r['stock']} ${r['unit']}'),
                  ),
              if (mode == 'orders') ...[
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Order number or supplier',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) =>
                      setState(() => query = v.trim().toLowerCase()),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('All orders'),
                      selected: !awaitingOnly,
                      onSelected: (_) => setState(() => awaitingOnly = false),
                    ),
                    ChoiceChip(
                      label: const Text('Awaiting delivery'),
                      selected: awaitingOnly,
                      onSelected: (_) => setState(() => awaitingOnly = true),
                    ),
                  ],
                ),
                if (matchingOrders.isEmpty) const Text('No matching orders'),
                for (final order in matchingOrders)
                  Card(
                    child: ListTile(
                      title: Text(order['po_no']),
                      subtitle: Text(
                        "${supplierNames[order['supplier_id']] ?? 'Unspecified supplier'}\n${order['status']} · ₹${order['total']}",
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: busy ? null : () => reviewOrder(order),
                    ),
                  ),
              ],
            ],
          ],
        ),
        bottomNavigationBar: form && ready
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    onPressed: busy || quantities.isEmpty ? null : () => save(),
                    child: Text(
                      purchase
                          ? 'Save purchase · ₹${total.toStringAsFixed(2)}'
                          : 'Save return',
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
