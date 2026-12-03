import 'dart:convert';
import 'dart:io';

typedef DataRowMap = Map<String, dynamic>;

String requestError(Object? raw, String endpoint) {
  final message = raw.toString().toLowerCase();
  if (message.contains('stock ochho')) {
    return 'Available stock has changed. Review the quantities.';
  }
  if (message.contains('return thai shake')) {
    return 'The quantity exceeds the remaining returnable amount.';
  }
  if (message.contains('inactive')) {
    return 'An item is inactive. Review the selected products.';
  }
  if (message.contains('not authenticated')) {
    return 'Your session has expired. Sign in again.';
  }
  if (message.contains('invalid email or password')) {
    return 'Invalid email or password.';
  }
  if (message.contains('too many sign-in')) {
    return 'Too many sign-in attempts. Try again in 15 minutes.';
  }
  if (message.contains('being processed')) {
    return 'Your bill is being processed. Check again shortly.';
  }
  if (message.contains('unknown rpc')) {
    return 'Update the inventory server to use this feature.';
  }
  if (message.contains('admin') || message.contains('permission')) {
    return 'Your account does not have permission for this action.';
  }
  return switch (endpoint) {
    'auth' => 'Sign-in failed. Check your account and dashboard URL.',
    'data' => 'Could not load inventory. Try again.',
    _ =>
      'Could not confirm this transaction. Check its history before retrying.',
  };
}

class InventoryApi {
  InventoryApi(this.origin);
  final Uri origin;
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);
  List<Cookie> cookies = [];

  Future<dynamic> post(String endpoint, DataRowMap body) async {
    final request = await client.postUrl(origin.resolve('/api/$endpoint'));
    request.followRedirects = false;
    request.headers.contentType = ContentType.json;
    request.cookies.addAll(cookies);
    request.write(jsonEncode(body));
    final response = await request.close().timeout(const Duration(seconds: 30));
    final data = jsonDecode(
      await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 30)),
    ) as DataRowMap;
    if (data['error'] != null) {
      throw Exception(requestError(data['error']['message'], endpoint));
    }
    if (response.statusCode != 200) {
      throw HttpException('Server returned ${response.statusCode}');
    }
    if (endpoint == 'auth') cookies = response.cookies;
    return data['data'];
  }

  static const billPageSize = 30;
  Future<List<DataRowMap>> bills(
    String query,
    int offset, {
    bool outstandingOnly = false,
    String? locationId,
  }) async {
    final term = query.trim().replaceAll(RegExp(r'[,％%]'), ' ').trim();
    if (query.trim().isNotEmpty && term.isEmpty) return [];
    final result = await post('data', {
      'action': 'select',
      'table': 'sales',
      'columns': '*, customers(name)',
      'filters': [
        if (locationId != null)
          {'column': 'location_id', 'op': 'eq', 'value': locationId},
        if (outstandingOnly)
          {
            'column': 'status',
            'op': 'in',
            'value': ['partial', 'unpaid'],
          },
      ],
      'orFilters': [
        if (term.isNotEmpty)
          'invoice_no.ilike.%$term%,customer_name.ilike.%$term%',
      ],
      'orders': [
        {'column': 'created_at', 'ascending': false},
        {'column': 'id', 'ascending': false},
      ],
      'range': {'from': offset, 'to': offset + billPageSize},
    });
    return (result as List).cast<DataRowMap>();
  }

  Future<List<DataRowMap>> rows(
    String table, {
    List<DataRowMap> filters = const [],
    List<DataRowMap> orders = const [],
    int? limit,
  }) async => (await post('data', {
    'table': table,
    'action': 'select',
    'filters': filters,
    'orders': orders,
    'orFilters': [],
    'limit': ?limit,
  }) as List).cast<DataRowMap>();
}
