import 'package:flutter/material.dart';

import 'inventory_api.dart';

class SalesReport extends StatefulWidget {
  const SalesReport({super.key, required this.api});
  final InventoryApi api;
  @override
  State<SalesReport> createState() => _SalesReportState();
}

class _SalesReportState extends State<SalesReport> {
  DateTime date = DateTime.now();
  late Future<List<DataRowMap>> report = load();
  Future<List<DataRowMap>> load() {
    final start = DateTime(date.year, date.month, date.day);
    return widget.api.rows(
      'sales',
      filters: [
        {
          'column': 'created_at',
          'op': 'gte',
          'value': start.toUtc().toIso8601String(),
        },
        {
          'column': 'created_at',
          'op': 'lte',
          'value': DateTime(
            date.year,
            date.month,
            date.day + 1,
          ).toUtc().subtract(const Duration(milliseconds: 1)).toIso8601String(),
        },
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Daily sales report')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_month),
          label: Text(MaterialLocalizations.of(context).formatMediumDate(date)),
          onPressed: () async {
            final selected = await showDatePicker(
              context: context,
              initialDate: date,
              firstDate: DateTime(2000),
              lastDate: DateTime.now(),
            );
            if (selected != null && mounted) {
              setState(() {
                date = selected;
                report = load();
              });
            }
          },
        ),
        FutureBuilder<List<DataRowMap>>(
          future: report,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return TextButton(
                onPressed: () => setState(() => report = load()),
                child: const Text('Could not load report. Retry'),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final rows = snapshot.data!;
            final total = rows.fold<num>(
              0,
              (sum, row) => sum + (row['grand_total'] as num? ?? 0),
            );
            final paid = rows.fold<num>(
              0,
              (sum, row) => sum + (row['paid_amount'] as num? ?? 0),
            );
            return Column(
              children: [
                ListTile(
                  title: const Text('Invoices'),
                  trailing: Text('${rows.length}'),
                ),
                ListTile(
                  title: const Text('Invoice total'),
                  trailing: Text('₹${total.toStringAsFixed(2)}'),
                ),
                ListTile(
                  title: const Text('Paid against these invoices'),
                  trailing: Text('₹${paid.toStringAsFixed(2)}'),
                ),
                ListTile(
                  title: const Text('Invoice balance'),
                  trailing: Text('₹${(total - paid).toStringAsFixed(2)}'),
                ),
                const Text(
                  'Original invoice amounts. Credit notes are shown separately on each bill.',
                ),
              ],
            );
          },
        ),
      ],
    ),
  );
}
