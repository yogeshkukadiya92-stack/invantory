import 'package:flutter/material.dart';

import 'live_counter.dart';
import 'counter_design.dart';

void main() => runApp(const InventoryApp());

class InventoryApp extends StatelessWidget {
  const InventoryApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: counterTheme(),
    home: const CounterHome(),
  );
}

class Product {
  final String name, sku, barcode;
  final int price, stock;
  const Product(this.name, this.sku, this.barcode, this.price, this.stock);
}

const products = [
  Product('Notebook', 'NB01', '890000000001', 60, 12),
  Product('Pen', 'PN01', '890000000002', 10, 30),
  Product('Folder', 'FL01', '890000000003', 45, 4),
];

class CounterHome extends StatefulWidget {
  const CounterHome({super.key});
  @override
  State<CounterHome> createState() => _CounterHomeState();
}

class _CounterHomeState extends State<CounterHome> {
  int page = 0;
  final cart = <Product, int>{};
  final sold = <Product, int>{};
  final bills = <int>[];
  final search = TextEditingController();
  int available(Product p) => p.stock - (sold[p] ?? 0);
  int get total =>
      cart.entries.fold(0, (sum, e) => sum + e.key.price * e.value);
  void go(int next) => setState(() {
    page = next;
    search.clear();
  });
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void save() {
    if (cart.isEmpty) return;
    setState(() {
      bills.add(total);
      for (final e in cart.entries) {
        sold[e.key] = (sold[e.key] ?? 0) + e.value;
      }
      cart.clear();
      page = 4;
    });
  }

  @override
  Widget build(BuildContext context) {
    final billing = page == 1;
    final titles = [
      'Inventory',
      'Create bill',
      'Check stock',
      'Bills',
      'Bill saved',
    ];
    final query = search.text.trim().toLowerCase();
    final matches = products.where(
      (p) => [
        p.name,
        p.sku,
        p.barcode,
      ].any((v) => v.toLowerCase().contains(query)),
    );
    return PopScope(
      canPop: page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) go(0);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(titles[page]),
          leading: page == 0 ? null : BackButton(onPressed: () => go(0)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (page != 0)
                Text(
                  'Demo inventory · This session only',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              if (page != 0) const SizedBox(height: 16),
              if (page == 0) ...[
                CounterBanner(
                  title: 'Live inventory',
                  subtitle: 'Sign in to your store to manage stock and sales.',
                  action: 'Open live inventory',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LiveCounter()),
                  ),
                ),
                const SizedBox(height: 22),
                Text(
                  'Demo counter',
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800, color: ink),
                ),
                const Text('Sample stock · Saved for this session'),
                const SizedBox(height: 8),
                ActionGrid(
                  children: [
                    CounterAction(
                      cart.isEmpty ? titles[1] : 'Continue bill',
                      Icons.receipt_long_outlined,
                      () => go(1),
                    ),
                    CounterAction(
                      titles[2],
                      Icons.inventory_2_outlined,
                      () => go(2),
                      color: const Color(0xffdfebf8),
                    ),
                    CounterAction(
                      titles[3],
                      Icons.history,
                      () => go(3),
                      color: const Color(0xfff5e6d7),
                    ),
                  ],
                ),
              ],
              if (billing || page == 2) ...[
                TextField(
                  controller: search,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    labelText: 'Name, SKU or barcode',
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (matches.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('No products found'),
                  ),
                for (final p in matches)
                  CounterProduct(
                    name: p.name,
                    sku: p.sku,
                    price: '₹${p.price}',
                    availability: '${available(p)} pieces available',
                    quantity: billing ? cart[p] ?? 0 : null,
                    remove: (cart[p] ?? 0) == 0
                        ? null
                        : () => setState(() {
                            if (cart[p] == 1) {
                              cart.remove(p);
                            } else {
                              cart[p] = cart[p]! - 1;
                            }
                          }),
                    add: (cart[p] ?? 0) >= available(p)
                        ? null
                        : () => setState(() => cart[p] = (cart[p] ?? 0) + 1),
                  ),
              ],
              if (page == 3 && bills.isEmpty)
                Text('Your saved bills will appear here'),
              if (page == 3)
                for (int i = bills.length - 1; i >= 0; i--)
                  ListTile(
                    title: Text('DEMO-${i + 1}'),
                    trailing: Text('₹${bills[i]}'),
                  ),
              if (page == 4) ...[
                const Icon(Icons.check_circle_outline, size: 56),
                Center(child: Text('DEMO-${bills.length} · ₹${bills.last}')),
                FilledButton(onPressed: () => go(1), child: Text('New bill')),
              ],
            ],
          ),
        ),
        bottomNavigationBar: billing
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: FilledButton(
                    onPressed: cart.isEmpty ? null : save,
                    child: Text('₹$total · Save bill'),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
