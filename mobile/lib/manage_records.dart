import 'package:flutter/material.dart';

import 'inventory_api.dart';

class ManageRecords extends StatefulWidget {
  const ManageRecords({super.key, required this.api, required this.products});
  final InventoryApi api;
  final bool products;
  @override
  State<ManageRecords> createState() => _ManageRecordsState();
}

class _ManageRecordsState extends State<ManageRecords> {
  late Future<List<DataRowMap>> records = load();
  String query = '';
  String get table => widget.products ? 'products' : 'customers';
  Future<List<DataRowMap>> load() => widget.api.rows(
    table,
    orders: [
      {'column': 'name', 'ascending': true},
    ],
  );
  Future<void> edit([DataRowMap? row]) async {
    final fields = widget.products
        ? [
            'name',
            'sku',
            'barcode',
            'unit',
            'selling_price',
            'purchase_price',
            'gst_rate',
            'min_stock_level',
          ]
        : ['name', 'phone', 'address', 'gstin'];
    final controllers = {
      for (final field in fields)
        field: TextEditingController(
          text: row?[field]?.toString() ?? (field == 'unit' ? 'pcs' : ''),
        ),
    };
    final form = GlobalKey<FormState>();
    bool saving = false;
    String? error;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, update) => PopScope(
          canPop: !saving,
          child: AlertDialog(
            title: Text(
              '${row == null ? 'Add' : 'Edit'} ${widget.products ? 'product' : 'customer'}',
            ),
            content: SizedBox(
              width: 420,
              child: Form(
                key: form,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final field in fields)
                        TextFormField(
                          controller: controllers[field],
                          enabled: !saving,
                          decoration: InputDecoration(
                            labelText: field.replaceAll('_', ' ').toUpperCase(),
                          ),
                          keyboardType:
                              field.contains('price') ||
                                  field == 'gst_rate' ||
                                  field == 'min_stock_level'
                              ? const TextInputType.numberWithOptions(
                                  decimal: true,
                                )
                              : TextInputType.text,
                          validator: (value) {
                            if ((field == 'name' || field == 'unit') &&
                                value!.trim().isEmpty) {
                              return 'Required';
                            }
                            if (field.contains('price') ||
                                field == 'gst_rate' ||
                                field == 'min_stock_level') {
                              final n = num.tryParse(
                                value!.isEmpty ? '0' : value,
                              );
                              if (n == null ||
                                  !n.isFinite ||
                                  n < 0 ||
                                  (field == 'gst_rate' && n > 100)) {
                                return 'Enter a valid amount';
                              }
                            }
                            return null;
                          },
                        ),
                      if (error != null) Text(error!),
                      if (saving) const LinearProgressIndicator(),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!form.currentState!.validate()) return;
                        update(() {
                          saving = true;
                          error = null;
                        });
                        final values = <String, dynamic>{};
                        for (final field in fields) {
                          final value = controllers[field]!.text.trim();
                          values[field] =
                              field.contains('price') ||
                                  field == 'gst_rate' ||
                                  field == 'min_stock_level'
                              ? num.parse(value.isEmpty ? '0' : value)
                              : value.isEmpty
                              ? null
                              : value;
                        }
                        try {
                          if (widget.products && row == null) {
                            await widget.api.post('rpc', {
                              'name': 'create_product',
                              'args': {
                                'p_product': values,
                                'p_opening_stock': 0,
                              },
                            });
                          } else {
                            await widget.api.post('data', {
                              'table': table,
                              'action': row == null ? 'insert' : 'update',
                              'values': values,
                              'filters': [
                                if (row != null)
                                  {
                                    'column': 'id',
                                    'op': 'eq',
                                    'value': row['id'],
                                  },
                              ],
                            });
                          }
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                          if (mounted) setState(() => records = load());
                        } catch (e) {
                          update(() {
                            saving = false;
                            error = e.toString().replaceFirst(
                              'Exception: ',
                              '',
                            );
                          });
                        }
                      },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
    for (final controller in controllers.values) {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.products ? 'Manage products' : 'Manage customers'),
      actions: [
        IconButton(
          tooltip: 'Refresh',
          onPressed: () => setState(() => records = load()),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => edit(),
      child: const Icon(Icons.add),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(labelText: 'Search records'),
            onChanged: (value) =>
                setState(() => query = value.trim().toLowerCase()),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<DataRowMap>>(
            future: records,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: TextButton(
                    onPressed: () => setState(() => records = load()),
                    child: const Text('Could not load records. Retry'),
                  ),
                );
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!
                  .where(
                    (row) => ['name', 'phone', 'sku', 'barcode'].any(
                      (field) => (row[field] ?? '')
                          .toString()
                          .toLowerCase()
                          .contains(query),
                    ),
                  )
                  .toList();
              if (rows.isEmpty) {
                return const Center(child: Text('No matching records'));
              }
              return ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final row = rows[index];
                  return ListTile(
                    title: Text(row['name']),
                    subtitle: Text(
                      widget.products
                          ? '${row['sku'] ?? ''} · ₹${row['selling_price'] ?? 0}'
                          : row['phone'] ?? '',
                    ),
                    trailing: const Icon(Icons.edit_outlined),
                    onTap: () => edit(row),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
