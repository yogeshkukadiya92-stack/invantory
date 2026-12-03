import 'package:flutter/material.dart';

import 'inventory_api.dart';

class CustomerPicker extends StatefulWidget {
  const CustomerPicker({super.key, required this.customers});
  final List<DataRowMap> customers;
  @override
  State<CustomerPicker> createState() => _CustomerPickerState();
}

class _CustomerPickerState extends State<CustomerPicker> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final digits = query.replaceAll(RegExp(r'\D'), '');
    final matches = widget.customers
        .where(
          (c) =>
              c['name'].toString().toLowerCase().contains(query) ||
              (digits.isNotEmpty &&
                  (c['phone'] ?? '')
                      .toString()
                      .replaceAll(RegExp(r'\D'), '')
                      .contains(digits)),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Choose customer')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Search name or phone',
                ),
                onChanged: (v) =>
                    setState(() => query = v.trim().toLowerCase()),
              ),
            ),
            ListTile(
              title: const Text('Walk-in customer'),
              onTap: () => Navigator.pop(context, <String, dynamic>{}),
            ),
            if (matches.isEmpty) const Text('No matching customers'),
            Expanded(
              child: ListView.builder(
                itemCount: matches.length,
                itemBuilder: (context, i) {
                  final c = matches[i];
                  return ListTile(
                    title: Text(c['name']),
                    subtitle: Text(c['phone'] ?? ''),
                    onTap: () => Navigator.pop(context, c),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
