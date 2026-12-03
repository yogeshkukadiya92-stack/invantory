import 'dart:math';

import 'package:flutter/material.dart';

import 'inventory_api.dart';
import 'bill_review.dart' show counterPayments;

class RecordPayment extends StatefulWidget {
  const RecordPayment({super.key, required this.api, required this.sale});
  final InventoryApi api;
  final DataRowMap sale;
  @override
  State<RecordPayment> createState() => _RecordPaymentState();
}

class _RecordPaymentState extends State<RecordPayment> {
  final amount = TextEditingController();
  final form = GlobalKey<FormState>();
  final requestId = List.generate(
    16,
    (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  String method = 'cash';
  String? error;
  bool busy = false;
  DataRowMap? pending;
  num get balance =>
      (widget.sale['grand_total'] as num) -
      (widget.sale['paid_amount'] as num? ?? 0);
  @override
  void dispose() {
    amount.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy) return;
    if (pending == null && !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    pending ??= {
      'p_sale_id': widget.sale['id'],
      'p_request_id': requestId,
      'p_amount': num.parse(amount.text.trim()),
      'p_method': method,
    };
    try {
      await widget.api.post('rpc', {
        'name': 'record_sale_payment',
        'args': pending,
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          error = e.toString().replaceFirst('Exception: ', '');
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(title: const Text('Record payment')),
      body: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.sale['invoice_no'],
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text('Invoice balance ₹${balance.toStringAsFixed(2)}'),
            const SizedBox(height: 20),
            TextFormField(
              controller: amount,
              enabled: !busy && pending == null,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Amount received',
                prefixText: '₹',
              ),
              validator: (value) {
                final text = value!.trim();
                final number = num.tryParse(text);
                if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
                    number == null ||
                    !number.isFinite ||
                    number <= 0 ||
                    number > balance) {
                  return 'Enter an amount within the invoice balance';
                }
                return null;
              },
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in counterPayments.entries.where(
                  (e) => ['cash', 'upi', 'card'].contains(e.key),
                ))
                  ChoiceChip(
                    label: Text(entry.value),
                    selected: method == entry.key,
                    onSelected: busy || pending != null
                        ? null
                        : (_) => setState(() => method = entry.key),
                  ),
              ],
            ),
            if (error != null) Text(error!),
            if (pending != null && !busy)
              const Text(
                'Check the bill before leaving. Retry uses the same payment request.',
              ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(
                busy
                    ? 'Saving payment…'
                    : pending == null
                    ? 'Confirm payment received'
                    : 'Retry payment',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
