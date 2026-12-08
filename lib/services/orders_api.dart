import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'auth_session.dart';
//adding a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

class OrdersApiException implements Exception {
  final String message;

  const OrdersApiException(this.message);

  @override
  String toString() => message;
}

class OrdersApi {
  OrdersApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('orders.php');
  final http.Client _client;
  final AuthSession _session;

  Future<List<Order>> fetchOrders() async {
    final response = await _client
        .get(
          _endpoint,
          headers: _session.authorizationHeaders,
        )
        .timeout(
          const Duration(seconds: 10),
        );

    if (response.statusCode != 200) {
      throw Exception('Server returned HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw const FormatException('Invalid response from orders API');
    }

    final data = decoded['data'];
    if (data is! List) {
      throw const FormatException('Orders API response has no order list');
    }

    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid order in API response');
      }
      return Order.fromJson(item);
    }).toList(growable: false);
  }

  Future<List<Order>> fetchAdminOrders() => fetchOrders();

  Future<Order> issueOrder({
    required String tenderId,
    required int quantity,
    String? poNumber,
  }) async {
    final body = <String, dynamic>{
      'action': 'issue',
      'tender_id': tenderId,
      'quantity': quantity,
      if (poNumber != null && poNumber.isNotEmpty) 'po_number': poNumber,
    };
    final response = await _client
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json',
            ..._session.authorizationHeaders,
          },
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _decodeResponse(response);
    if (response.statusCode != 201 || decoded['success'] != true) {
      final message = decoded['message'];
      throw OrdersApiException(
        message is String ? message : 'Pesanan tidak dapat dikeluarkan.',
      );
    }
    return _parseOrder(decoded['data']);
  }

  // ADDED: Admin confirms delivery ('Diterima' -> 'Dihantar')
  Future<Order> markDelivered(String orderId) async {
    final response = await _client
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json',
            ..._session.authorizationHeaders,
          },
          body: jsonEncode({
            'action': 'deliver',
            'order_id': orderId.trim(),
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw OrdersApiException(
        message is String ? message : 'Status penghantaran tidak dapat dikemas kini.',
      );
    }
    return _parseOrder(decoded['data']);
  }

  Future<Order> acceptOrder(String orderId) async {
    final response = await _client
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json',
            ..._session.authorizationHeaders,
          },
          body: jsonEncode({'order_id': orderId.trim()}),
        )
        .timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      Map<String, dynamic>? decoded;
      try {
        final value = jsonDecode(response.body);
        if (value is Map<String, dynamic>) decoded = value;
      } on FormatException {
        decoded = null;
      }
      final message = decoded?['message'];
      throw OrdersApiException(
        message is String ? message : 'Pesanan tidak dapat diterima.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> ||
        decoded['success'] != true ||
        decoded['data'] is! Map<String, dynamic>) {
      throw const OrdersApiException('Jawapan penerimaan pesanan tidak sah.');
    }

    try {
      final order = Order.fromJson(decoded['data'] as Map<String, dynamic>);
      if (order.status != 'Diterima') {
        throw const OrdersApiException(
          'Status pesanan tidak dikemas kini kepada Diterima.',
        );
      }
      return order;
    } on FormatException {
      throw const OrdersApiException(
        'Maklumat pesanan daripada server tidak lengkap.',
      );
    } on TypeError {
      throw const OrdersApiException(
        'Maklumat pesanan daripada server tidak lengkap.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const OrdersApiException('Server memulangkan jawapan tidak sah.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const OrdersApiException('Format jawapan server tidak sah.');
    }
    return decoded;
  }

  Order _parseOrder(dynamic data) {
    if (data is! Map<String, dynamic>) {
      throw const OrdersApiException(
        'Maklumat pesanan daripada server tidak sah.',
      );
    }
    try {
      return Order.fromJson(data);
    } on TypeError {
      throw const OrdersApiException(
        'Maklumat pesanan daripada server tidak lengkap.',
      );
    }
  }
}
