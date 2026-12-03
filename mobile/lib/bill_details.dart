import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'inventory_api.dart';
import 'record_payment.dart';
import 'bill_review.dart' show counterPayments;
import 'stock_operations.dart';

class BillDetails extends StatefulWidget {
  const BillDetails({
    super.key,
    required this.api,
    required this.sale,
    required this.location,
    required this.locationName,
  });
  final InventoryApi api;
  final DataRowMap sale;
  final String location, locationName;
  @override
  State<BillDetails> createState() => _BillDetailsState();
}

class _BillDetailsState extends State<BillDetails> {
  late Future<List<List<DataRowMap>>> details = load();
  Future<List<List<DataRowMap>>> load() async {
    final filter = [
      {'column': 'sale_id', 'op': 'eq', 'value': widget.sale['id']},
    ];
    final data = await Future.wait([
      widget.api.rows('sale_items', filters: filter),
      widget.api.rows('sale_returns', filters: filter),
      widget.api.rows(
        'sales',
        filters: [
          {'column': 'id', 'op': 'eq', 'value': widget.sale['id']},
        ],
      ),
    ]);
    final customerId = data[2].firstOrNull?['customer_id'];
    final customers = customerId == null
        ? <DataRowMap>[]
        : await widget.api.rows(
            'customers',
            filters: [
              {'column': 'id', 'op': 'eq', 'value': customerId},
            ],
          );
    return [...data, customers];
  }

  String money(num value) => '₹${value.toStringAsFixed(2)}';
  Widget amount(String label, num value) =>
      ListTile(dense: true, title: Text(label), trailing: Text(money(value)));
  Future<void> openReturn(DataRowMap sale) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => StockOperations(
          api: widget.api,
          location: widget.location,
          locationName: widget.locationName,
          mode: 'return',
          sale: sale,
        ),
      ),
    );
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result)));
    setState(() => details = load());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.sale['invoice_no'])),
    body: FutureBuilder<List<List<DataRowMap>>>(
      future: details,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(() => details = load()),
              child: const Text('Could not load bill. Retry'),
            ),
          );
        }
        final data = snapshot.requireData;
        if (data[2].isEmpty) {
          return const Center(child: Text('This bill is no longer available.'));
        }
        final sale = data[2].single;
        final num total = sale['grand_total'] ?? 0,
            paid = sale['paid_amount'] ?? 0;
        final date = DateTime.tryParse(sale['created_at']?.toString() ?? '')
            ?.toLocal();
        final balance = (total - paid).clamp(0, double.infinity);
        final customer =
            data[3].firstOrNull?['name'] ??
            sale['customer_name'] ??
            (sale['customer_id'] == null
                ? 'Walk-in customer'
                : 'Customer record unavailable');
        final dateLabel = date == null
            ? null
            : MaterialLocalizations.of(context).formatMediumDate(date);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(balance > 0 ? 'Invoice balance' : 'Paid in full'),
                    Text(
                      money(balance > 0 ? balance : total),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text([customer, ?dateLabel].join(' · ')),
                    const Divider(),
                    TextButton.icon(
                      icon: const Icon(Icons.copy_outlined),
                      label: const Text('Copy bill summary'),
                      onPressed: () async {
                        final summary = [
                          'Invoice ${sale['invoice_no']}',
                          ?dateLabel,
                          'Billed to: $customer',
                          'Invoice total: ${money(total)}',
                          'Paid: ${money(paid)}',
                          'Invoice balance: ${money(balance)}',
                          for (final credit in data[1])
                            'Credit note ${credit['return_no']}: ${money(credit['total'])}',
                        ].join('\n');
                        try {
                          await Clipboard.setData(ClipboardData(text: summary));
                        } on PlatformException {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Could not copy the summary. Try again.',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Bill summary copied'),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (balance > 0)
              FilledButton.icon(
                icon: const Icon(Icons.payments_outlined),
                label: const Text('Record payment'),
                onPressed: () async {
                  final saved = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          RecordPayment(api: widget.api, sale: sale),
                    ),
                  );
                  if (saved == true && mounted) {
                    setState(() => details = load());
                  }
                },
              ),
            if (sale['payment_receipts'] is List)
              for (final receipt in sale['payment_receipts'])
                amount(
                  'Payment · ${receipt['method']} · ${receipt['created_at'].toString().split('T').first}',
                  receipt['amount'],
                ),
            Text('Items', style: Theme.of(context).textTheme.titleLarge),
            for (final item in data[0])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item['product_name']),
                subtitle: Text(
                  '${item['quantity']} ${item['unit']} × ${money(item['price'])} · GST ${item['gst_rate'] ?? 0}%',
                ),
                trailing: Text(money(item['line_total'])),
              ),
            const Divider(),
            amount('Subtotal', sale['subtotal'] ?? 0),
            amount('GST', sale['tax_total'] ?? 0),
            amount('Discount', sale['discount'] ?? 0),
            amount('Invoice total', total),
            if (sale['payment_method'] != null)
              ListTile(
                dense: true,
                title: const Text('Payment method'),
                trailing: Text(
                  counterPayments[sale['payment_method']] ??
                      sale['payment_method'].toString(),
                ),
              ),
            amount('Paid', paid),
            if (data[1].isNotEmpty) ...[
              Text(
                'Credit notes',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              for (final credit in data[1])
                amount(credit['return_no'], credit['total']),
            ],
            if (data[0].isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => openReturn(sale),
                icon: const Icon(Icons.assignment_return_outlined),
                label: const Text('Return items'),
              ),
          ],
        );
      },
    ),
  );
}
