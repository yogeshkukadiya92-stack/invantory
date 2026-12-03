import 'dart:convert';
import 'dart:math';
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'scan_barcode.dart';
import 'manage_records.dart';
import 'sales_report.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'inventory_api.dart';
import 'location_inventory.dart';
import 'bill_details.dart';
import 'bill_review.dart';
import 'customer_picker.dart';
import 'counter_design.dart';
import 'stock_operations.dart';

class LiveCounter extends StatefulWidget {
  const LiveCounter({super.key});
  @override
  State<LiveCounter> createState() => _LiveCounterState();
}

class _LiveCounterState extends State<LiveCounter> {
  final server = TextEditingController(
    text: const String.fromEnvironment(
      'INVENTORY_URL',
      defaultValue: 'https://invantory.yogeshaihub.in',
    ),
  );
  final email = TextEditingController(),
      password = TextEditingController(),
      search = TextEditingController();
  late final prefs = SharedPreferencesAsync();
  InventoryApi? api;
  String user = '',
      location = '',
      locationName = '',
      page = 'login',
      message = '',
      key = '';
  String payment = 'cash';
  bool busy = false;
  bool passwordVisible = false;
  List<DataRowMap> locations = [];
  int visibleCount = 40;
  StockFilter stockFilter = StockFilter.all;
  List<DataRowMap> catalog = [];
  List<DataRowMap> stock = [], history = [];
  Map<String, int> cart = {};
  DataRowMap? pending, customer;
  String get draftKey => 'bill:${api!.origin.origin}:$user:$location';
  @override
  void dispose() {
    api?.client.close(force: true);
    for (final c in [server, email, password, search]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> run(Future<void> Function() work) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = '';
    });
    try {
      await work();
    } on TimeoutException {
      message = 'The server took too long. Check your connection and retry.';
    } on SocketException {
      message = 'Cannot connect to the dashboard. Check the network and dashboard URL.';
    } catch (e) {
      if (mounted) message = e.toString().replaceFirst('Exception: ', '');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> login() async {
    final url = Uri.tryParse(server.text.trim());
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      throw Exception('Enter your HTTPS dashboard URL');
    }
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      throw Exception('Enter your email and password');
    }
    api?.client.close();
    api = InventoryApi(url);
    final auth = await api!.post('auth', {
      'action': 'signIn',
      'email': email.text.trim(),
      'password': password.text,
    });
    user = auth['user']['id'];
    locations = await api!.rows('locations');
    if (locations.isEmpty) {
      throw Exception('Add a stock location in Settings');
    }
    final loc = locations.firstWhere(
      (r) => r['is_default'] == true,
      orElse: () => locations.first,
    );
    await selectLocation(loc);
    password.clear();
    passwordVisible = false;
    page = 'home';
  }

  Future<void> selectLocation(DataRowMap loc) async {
    final id = loc['id'] as String;
    final rows = await loadStock(id);
    final raw = await prefs.getString('bill:${api!.origin.origin}:$user:$id');
    final draft = raw == null ? null : jsonDecode(raw);
    final nextCart = Map<String, int>.from(draft?['cart'] ?? {});
    location = id;
    locationName = loc['name'];
    stock = rows;
    catalog = [];
    cart = nextCart;
    pending = draft?['pending'];
    customer = draft?['customer'];
    final restored = pending?['p_payment_method'] ?? draft?['payment'];
    payment = counterPayments.containsKey(restored) ? restored : 'cash';
    key = draft?['key'] ?? '';
  }

  Future<void> refresh() async => stock = await loadStock(location);

  Future<List<DataRowMap>> loadStock(String id) => api!.rows(
    'location_stock',
    filters: [
      {'column': 'location_id', 'op': 'eq', 'value': id},
      {'column': 'is_active', 'op': 'eq', 'value': true},
    ],
    orders: [
      {'column': 'name', 'ascending': true},
    ],
  );

  Future<void> persist() => prefs.setString(
    draftKey,
    jsonEncode({
      'cart': cart,
      'key': key,
      'pending': pending,
      'customer': customer,
      'payment': payment,
    }),
  );
  Future<void> chooseCustomer() async {
    final customers = await api!.rows(
      'customers',
      orders: [
        {'column': 'name', 'ascending': true},
      ],
    );
    if (!mounted) return;
    final picked = await Navigator.push<DataRowMap>(
      context,
      MaterialPageRoute(builder: (_) => CustomerPicker(customers: customers)),
    );
    if (picked == null) return;
    customer = picked.isEmpty
        ? null
        : {'id': picked['id'], 'name': picked['name']};
    await persist();
  }

  Future<void> change(DataRowMap r, int delta) async {
    final id = r['product_id'] as String;
    final q = (cart[id] ?? 0) + delta;
    if (q < 0 || q > (r['stock'] as num) && delta > 0) {
      throw Exception('Insufficient stock');
    }
    if (q == 0) {
      cart.remove(id);
    } else {
      cart[id] = q;
    }
    await persist();
  }

  Future<void> submit({int? receivedPaise}) async {
    if (pending == null) {
      final items = <DataRowMap>[];
      for (final entry in cart.entries) {
        final r = stock.where((r) => r['product_id'] == entry.key).firstOrNull;
        if (r == null || entry.value > r['stock']) {
          throw Exception('Review unavailable items in the draft');
        }
        items.add({
          'product_id': entry.key,
          'price': r['selling_price'],
          'quantity': entry.value,
        });
      }
      if (items.isEmpty) return;
      key = List.generate(
        16,
        (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      pending = {
        'p_request_id': key,
        'p_customer_id': customer?['id'],
        'p_location_id': location,
        'p_items': items,
        'p_payment_method': receivedPaise == 0 ? 'credit' : payment,
        'p_paid_amount': receivedPaise == null ? null : receivedPaise / 100,
      };
    }
    await persist();
    final result = await api!.post('rpc', {
      'name': 'create_mobile_sale',
      'args': pending,
    });
    if (result['rejected'] == true) {
      pending = null;
      await persist();
      await refresh();
      throw Exception(requestError(result['message'], 'rpc'));
    }
    await prefs.remove(draftKey);
    cart = {};
    customer = null;
    payment = 'cash';
    pending = null;
    page = 'home';
    message = '${result['invoice_no']} · ₹${result['grand_total']}';
    await refresh();
  }

  Future<void> scan() async {
    final value = await scanBarcode(
      context,
      'Scan barcode',
      manualLabel: 'Search manually',
      cameraUnavailable:
          'Camera unavailable. Search by product name or barcode.',
    );
    if (!mounted || value == null) return;
    search.text = value;
    if (page == 'stock') {
      stockFilter = StockFilter.all;
      visibleCount = 40;
    }
    final r = (page == 'stock' ? catalog : stock)
        .where((r) => r['barcode'] == value)
        .firstOrNull;
    if (r == null) {
      message = 'Barcode not found';
      return;
    }
    if (page == 'bill') await change(r, 1);
  }

  String billQuery = '';
  bool thisLocationOnly = false;
  bool outstandingOnly = false;
  bool moreBills = false;
  int billOffset = 0;
  Future<void> loadBills(
    String query, {
    bool append = false,
    bool? outstanding,
    bool? localOnly,
  }) async {
    final offset = append ? billOffset : 0;
    final rows = await api!.bills(
      query,
      offset,
      locationId: (localOnly ?? thisLocationOnly) ? location : null,
      outstandingOnly: outstanding ?? outstandingOnly,
    );
    final page = rows.take(InventoryApi.billPageSize);
    final previous = append ? history : <DataRowMap>[];
    final ids = previous.map((row) => row['id']).toSet();
    history = [...previous, ...page.where((row) => ids.add(row['id']))];
    billOffset = offset + page.length;
    outstandingOnly = outstanding ?? outstandingOnly;
    thisLocationOnly = localOnly ?? thisLocationOnly;
    billQuery = query;
    moreBills = rows.length > InventoryApi.billPageSize;
  }

  Future<void> findBill() => run(() => loadBills(search.text.trim()));
  Future<void> operation(
    String mode, {
    DataRowMap? sale,
    DataRowMap? product,
  }) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => StockOperations(
          api: api!,
          location: location,
          locationName: locationName,
          mode: mode,
          sale: sale,
          product: product,
        ),
      ),
    );
    if (mounted && result != null) setState(() => message = result);
  }

  @override
  Widget build(BuildContext context) {
    final billing = page == 'bill';
    final query = search.text.trim().toLowerCase();
    final stockPage = page == 'stock';
    final matches = (stockPage ? catalog : stock).where(
      (r) => [
        'name',
        'sku',
        'barcode',
      ].any((k) => (r[k] ?? '').toString().toLowerCase().contains(query)),
    );
    final entries = stockPage ? matches.where(stockFilter.includes) : matches;
    final visibleEntries = entries.take(visibleCount + 1).toList();
    final lines = [
      if (billing)
        for (final row in stock)
          if (cart.containsKey(row['product_id']))
            BillLine(row, cart[row['product_id']]!),
    ];
    final total = lines.fold<int>(
      0,
      (sum, line) => sum + line.subtotal + line.gst,
    );
    void open(String next) {
      visibleCount = 40;
      stockFilter = StockFilter.all;
      page = next;
      search.clear();
      message = '';
    }

    return PopScope(
      canPop: !busy && (page == 'home' || page == 'login'),
      onPopInvokedWithResult: (done, _) {
        if (!done && !busy) setState(() => open('home'));
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(switch (page) {
            'login' => 'Staff sign in',
            'bill' => 'Create bill',
            'stock' => 'Check stock',
            'history' => 'Recent bills',
            _ => 'Store counter',
          }),
          actions: [
            if (page == 'home')
              IconButton(
                tooltip: 'Refresh stock',
                onPressed: busy ? null : () => run(refresh),
                icon: const Icon(Icons.refresh),
              ),
            if (page != 'login')
              IconButton(
                tooltip: 'Sign out',
                onPressed: busy
                    ? null
                    : () => run(() async {
                        final confirmed = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Sign out?'),
                            content: const Text(
                              'Your unfinished bill is saved on this device for this account.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Stay signed in'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: const Text('Sign out'),
                              ),
                            ],
                          ),
                        );
                        if (confirmed != true) return;
                        await persist();
                        api?.client.close(force: true);
                        api = null;
                        cart = {};
                        pending = null;
                        customer = null;
                        stock = [];
                        catalog = [];
                        history = [];
                        locations = [];
                        user = '';
                        location = '';
                        locationName = '';
                        password.clear();
                        open('login');
                      }),
                icon: const Icon(Icons.logout),
              ),
          ],
          leading: BackButton(
            onPressed: busy
                ? null
                : () {
                    if (page == 'home' || page == 'login') {
                      Navigator.pop(context);
                    } else {
                      setState(() => open('home'));
                    }
                  },
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (busy) const LinearProgressIndicator(),
              if (message.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(message),
                ),
              if (page == 'login') ...[
                const CounterBanner(
                  title: 'Store access',
                  subtitle: 'Use your inventory dashboard account to sign in.',
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: server,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(labelText: 'Dashboard URL'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.username],
                  decoration: InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: !passwordVisible,
                  autofillHints: const [AutofillHints.password],
                  onSubmitted: (_) => run(login),
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: passwordVisible
                          ? 'Hide password'
                          : 'Show password',
                      onPressed: () =>
                          setState(() => passwordVisible = !passwordVisible),
                      icon: Icon(
                        passwordVisible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: busy ? null : () => run(login),
                  child: Text('Sign in'),
                ),
              ],
              if (page == 'home') ...[
                if (locations.length > 1)
                  InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Stock location',
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        key: ValueKey(location),
                        value: location,
                        isExpanded: true,
                        items: [
                          for (final loc in locations)
                            DropdownMenuItem(
                              value: loc['id'] as String,
                              child: Text(loc['name']),
                            ),
                        ],
                        onChanged: busy
                            ? null
                            : (id) {
                                if (id == null || id == location) return;
                                run(
                                  () => selectLocation(
                                    locations.firstWhere(
                                      (loc) => loc['id'] == id,
                                    ),
                                  ),
                                );
                              },
                      ),
                    ),
                  ),
                CounterBanner(
                  title: locationName,
                  subtitle: '${stock.length} products at this location',
                  action: cart.isEmpty ? 'Create bill' : 'Continue bill',
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          await refresh();
                          open('bill');
                        }),
                ),
                const SizedBox(height: 16),
                ActionGrid(
                  children: [
                    CounterAction(
                      'Daily sales report',
                      Icons.bar_chart,
                      busy
                          ? null
                          : () => run(() async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SalesReport(api: api!),
                                ),
                              );
                            }),
                    ),
                    for (final products in [true, false])
                      CounterAction(
                        products ? 'Manage products' : 'Manage customers',
                        products
                            ? Icons.category_outlined
                            : Icons.people_outline,
                        busy
                            ? null
                            : () => run(() async {
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ManageRecords(
                                      api: api!,
                                      products: products,
                                    ),
                                  ),
                                );
                                await refresh();
                              }),
                      ),
                    CounterAction(
                      'Check stock',
                      Icons.inventory_2_outlined,
                      busy
                          ? null
                          : () => run(() async {
                              await refresh();
                              final products = await api!.rows(
                                'products',
                                filters: [
                                  {
                                    'column': 'is_active',
                                    'op': 'eq',
                                    'value': true,
                                  },
                                ],
                                orders: [
                                  {'column': 'name', 'ascending': true},
                                ],
                              );
                              catalog = locationInventory(products, stock);
                              open('stock');
                            }),
                    ),
                    CounterAction(
                      'Record purchase',
                      Icons.add_box_outlined,
                      busy ? null : () => operation('purchase'),
                    ),
                    CounterAction(
                      'Recent bills',
                      Icons.receipt_long_outlined,
                      busy
                          ? null
                          : () => run(() async {
                              await loadBills(
                                '',
                                outstanding: false,
                                localOnly: false,
                              );
                              open('history');
                            }),
                      color: const Color(0xffdfebf8),
                    ),
                    CounterAction(
                      'Purchase history',
                      Icons.history,
                      busy ? null : () => operation('orders'),
                      color: const Color(0xffdfebf8),
                    ),
                    CounterAction(
                      'Low stock',
                      Icons.production_quantity_limits,
                      busy ? null : () => operation('low'),
                      color: const Color(0xfff5e6d7),
                    ),
                  ],
                ),
              ],
              if (page == 'history') ...[
                TextField(
                  controller: search,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    labelText: 'Invoice number or customer name',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: busy ? null : findBill,
                    ),
                  ),
                  onSubmitted: (_) => findBill(),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    if (locations.length > 1)
                      FilterChip(
                        label: Text(locationName),
                        selected: thisLocationOnly,
                        onSelected: busy
                            ? null
                            : (value) => run(
                                () => loadBills(
                                  search.text.trim(),
                                  localOnly: value,
                                ),
                              ),
                      ),
                    FilterChip(
                      label: const Text('Outstanding only'),
                      selected: outstandingOnly,
                      onSelected: busy
                          ? null
                          : (value) => run(
                              () => loadBills(
                                search.text.trim(),
                                outstanding: value,
                              ),
                            ),
                    ),
                  ],
                ),
                if (billQuery.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InputChip(
                      label: Text(billQuery),
                      onDeleted: busy
                          ? null
                          : () {
                              search.clear();
                              findBill();
                            },
                    ),
                  ),
                if (history.isEmpty)
                  Text(
                    billQuery.isNotEmpty
                        ? 'No matching bills'
                        : outstandingOnly
                        ? 'No outstanding bills'
                        : 'No bills yet',
                  ),
                for (final r in history)
                  ListTile(
                    title: Text(r['invoice_no']),
                    subtitle: Text(
                      r['customers']?['name'] ??
                          r['customer_name'] ??
                          (r['customer_id'] == null
                              ? 'Walk-in customer'
                              : 'View bill'),
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => BillDetails(
                          api: api!,
                          sale: r,
                          location: location,
                          locationName: locationName,
                        ),
                      ),
                    ),
                    trailing: Text(
                      ['partial', 'unpaid'].contains(r['status'])
                          ? '₹${((num.parse(r['grand_total'].toString()) - num.parse((r['paid_amount'] ?? 0).toString())).clamp(0, double.infinity)).toStringAsFixed(2)} due'
                          : '₹${r['grand_total']}',
                    ),
                  ),
                if (moreBills)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => run(() => loadBills(billQuery, append: true)),
                    child: const Text('Show more bills'),
                  ),
              ],
              if (billing)
                ListTile(
                  title: Text(customer?['name'] ?? 'Walk-in customer'),
                  subtitle: const Text('Customer'),
                  trailing: const Icon(Icons.person_search),
                  onTap: busy || pending != null
                      ? null
                      : () => run(chooseCustomer),
                ),
              if (billing) ...[
                const Text('Payment received by'),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final method in counterPayments.entries)
                      ChoiceChip(
                        label: Text(method.value),
                        selected: method.key == payment,
                        onSelected: busy || pending != null
                            ? null
                            : (_) => run(() async {
                                payment = method.key;
                                await persist();
                              }),
                      ),
                  ],
                ),
              ],
              if (billing || page == 'stock') ...[
                TextField(
                  controller: search,
                  onChanged: (_) => setState(() => visibleCount = 40),
                  decoration: InputDecoration(
                    labelText: 'Name, SKU or barcode',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.qr_code_scanner),
                      onPressed: busy || billing && pending != null
                          ? null
                          : () => run(scan),
                    ),
                  ),
                ),
                if (stockPage) ...[
                  const SizedBox(height: 12),
                  Text(
                    locationName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final filter in StockFilter.values)
                        ChoiceChip(
                          label: Text(
                            '${filter.label} (${matches.where(filter.includes).length})',
                          ),
                          selected: stockFilter == filter,
                          onSelected: (_) => setState(() {
                            stockFilter = filter;
                            visibleCount = 40;
                          }),
                        ),
                    ],
                  ),
                ],
                if (visibleEntries.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      stockPage &&
                              query.isEmpty &&
                              stockFilter != StockFilter.all
                          ? 'No products in this stock category.'
                          : 'No matching products',
                    ),
                  ),
                for (final r in visibleEntries.take(visibleCount))
                  CounterProduct(
                    name: r['name'],
                    sku: r['sku'],
                    price: '₹${r['selling_price']}',
                    availability: stockPage
                        ? 'Available: ${r['stock']} ${r['unit']} · Minimum: ${r['min_stock_level'] ?? 0} ${r['unit']}'
                        : '${r['stock']} ${r['unit']} available',
                    quantity: billing ? cart[r['product_id']] ?? 0 : null,
                    onOpen: billing
                        ? null
                        : () => operation('batches', product: r),
                    remove:
                        busy ||
                            pending != null ||
                            (cart[r['product_id']] ?? 0) == 0
                        ? null
                        : () => run(() => change(r, -1)),
                    add:
                        busy ||
                            pending != null ||
                            (cart[r['product_id']] ?? 0) + 1 > r['stock']
                        ? null
                        : () => run(() => change(r, 1)),
                  ),
                if (visibleEntries.length > visibleCount)
                  TextButton(
                    onPressed: () => setState(() => visibleCount += 40),
                    child: Text('Show more products'),
                  ),
                if (billing && pending == null)
                  for (final id in cart.keys.where(
                    (id) => !stock.any((r) => r['product_id'] == id),
                  ))
                    ListTile(
                      title: Text('Product unavailable'),
                      trailing: IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: busy
                            ? null
                            : () => run(() async {
                                cart.remove(id);
                                await persist();
                              }),
                      ),
                    ),
              ],
            ],
          ),
        ),
        bottomNavigationBar: billing
            ? SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: FilledButton(
                    onPressed: busy || cart.isEmpty
                        ? null
                        : () => run(() async {
                            if (pending == null) {
                              if (lines.length != cart.length ||
                                  lines.any(
                                    (line) =>
                                        line.quantity > line.product['stock'],
                                  )) {
                                throw Exception(
                                  'Review unavailable items in the draft',
                                );
                              }
                              final received = await Navigator.push<int>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => BillReview(
                                    lines: lines,
                                    payment: payment,
                                    customer:
                                        customer?['name'] ?? 'Walk-in customer',
                                    location: locationName,
                                  ),
                                ),
                              );
                              if (received == null || !mounted) return;
                              await submit(
                                receivedPaise: received == total
                                    ? null
                                    : received,
                              );
                              return;
                            }
                            await submit();
                          }),
                    child: Text(
                      pending != null
                          ? 'Check bill / retry'
                          : '${cash(total)} · Review bill',
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
