import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_mobile/inventory_api.dart';

class RecordingApi extends InventoryApi {
  RecordingApi() : super(Uri.parse('http://localhost'));
  late DataRowMap request;
  @override
  Future<dynamic> post(String endpoint, DataRowMap body) async {
    request = body;
    return [];
  }
}

void main() {
  test('Outstanding bill search retains its filter on the next page', () async {
    final api = RecordingApi();
    addTearDown(() => api.client.close());
    await api.bills('Patel', 30, outstandingOnly: true);
    expect(api.request['filters'], [
      {
        'column': 'status',
        'op': 'in',
        'value': ['partial', 'unpaid'],
      },
    ]);
    expect(api.request['range']['from'], 30);
    expect(
      api.request['orFilters'].single,
      contains('customer_name.ilike.%Patel%'),
    );
    await api.bills('Patel', 30, outstandingOnly: true, locationId: 'shop');
    expect(
      api.request['filters'],
      contains(equals({'column': 'location_id', 'op': 'eq', 'value': 'shop'})),
    );
    expect(api.request['filters'], hasLength(2));
    await api.bills('', 0);
    expect(api.request['filters'], isEmpty);
  });
  test(
    'Stock requests reuse the staff login session and location filter',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final api = InventoryApi(Uri.parse('http://127.0.0.1:${server.port}'));
      addTearDown(() async {
        api.client.close(force: true);
        await server.close(force: true);
      });
      server.listen((req) async {
        final body = jsonDecode(await utf8.decoder.bind(req).join());
        if (req.uri.path == '/api/auth') {
          req.response.cookies.add(Cookie('inventory_session', 'test-session'));
          req.response.write(
            jsonEncode({
              'data': {
                'user': {'id': 'staff'},
              },
            }),
          );
        } else {
          expect(req.cookies.single.value, 'test-session');
          expect(body['table'], 'location_stock');
          expect(body['filters'].single['value'], 'shop');
          req.response.write(
            jsonEncode({
              'data': [
                {'stock': 3.5},
              ],
            }),
          );
        }
        await req.response.close();
      });
      await api.post('auth', {'action': 'signIn'});
      final stock = await api.rows(
        'location_stock',
        filters: [
          {'column': 'location_id', 'op': 'eq', 'value': 'shop'},
        ],
      );
      expect(stock.single['stock'], 3.5);
    },
  );
}
