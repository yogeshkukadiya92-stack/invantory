import 'package:flutter/material.dart';

import 'counter_design.dart';
import 'inventory_api.dart';

class BillLine {
  BillLine(this.product, this.quantity);
  final DataRowMap product;
  final int quantity;
  int get subtotal =>
      (quantity * (product['selling_price'] as num) * 100).round();
  int get gst => (subtotal * (product['gst_rate'] ?? 0) / 100).round();
}

String cash(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

const counterPayments = {'cash': 'Cash', 'upi': 'UPI', 'card': 'Card'};

class BillReview extends StatefulWidget {
  const BillReview({
    super.key,
    required this.lines,
    required this.customer,
    required this.location,
    required this.payment,
  });
  final List<BillLine> lines;
  final String customer, location, payment;
  @override
  State<BillReview> createState() => _BillReviewState();
}

class _BillReviewState extends State<BillReview> {
  String status = 'Paid in full', entered = '';
  int? received(int total) {
    if (status == 'Paid in full') return total;
    if (status == 'Unpaid') return 0;
    final value = entered.trim();
    if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(value)) return null;
    final parts = value.split('.');
    final amount = int.tryParse(
      parts.first + (parts.length == 2 ? parts[1] : '').padRight(2, '0'),
    );
    return amount != null && amount > 0 && amount < total ? amount : null;
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final subtotal = lines.fold<int>(0, (sum, l) => sum + l.subtotal);
    final gst = lines.fold<int>(0, (sum, l) => sum + l.gst);
    final total = subtotal + gst;
    final paid = received(total);
    return Scaffold(
      appBar: AppBar(title: const Text('Review bill')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            CounterBanner(
              title: cash(subtotal + gst),
              subtitle: status == 'Unpaid'
                  ? 'Unpaid · ${widget.location}'
                  : '${counterPayments[widget.payment]} payment · ${widget.location}',
            ),
            const SizedBox(height: 12),
            Text(
              'Payment status',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final choice in [
                  'Paid in full',
                  'Partially paid',
                  'Unpaid',
                ])
                  ChoiceChip(
                    label: Text(choice),
                    selected: status == choice,
                    onSelected: total == 0 && choice != 'Paid in full'
                        ? null
                        : (_) => setState(() => status = choice),
                  ),
              ],
            ),
            if (status == 'Partially paid')
              TextFormField(
                initialValue: entered,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount received',
                  prefixText: '₹ ',
                  errorText: entered.isNotEmpty && paid == null
                      ? 'Enter an amount above zero and below the bill total.'
                      : null,
                ),
                onChanged: (v) => setState(() => entered = v),
              ),
            if (paid != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Balance due'),
                trailing: Text(cash(total - paid)),
              ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.person_outline),
              title: Text(widget.customer),
              subtitle: const Text('Billed to'),
            ),
            Text(
              'Items (${lines.length})',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final line in lines)
              Card(
                child: ListTile(
                  title: Text(line.product['name']),
                  subtitle: Text(
                    '${line.quantity} ${line.product['unit']} × ₹${line.product['selling_price']}\nGST ${line.product['gst_rate'] ?? 0}% · ${cash(line.gst)}',
                  ),
                  trailing: Text(cash(line.subtotal + line.gst)),
                ),
              ),
            const SizedBox(height: 12),
            ListTile(
              title: const Text('Subtotal'),
              trailing: Text(cash(subtotal)),
            ),
            ListTile(title: const Text('GST'), trailing: Text(cash(gst))),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton(
            onPressed: paid == null ? null : () => Navigator.pop(context, paid),
            child: Text('Save bill · ${cash(subtotal + gst)}'),
          ),
        ),
      ),
    );
  }
}
