import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'auth_session.dart';
//adding a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

class InvoicesApiException implements Exception {
  final String message;

  const InvoicesApiException(this.message);

  @override
  String toString() => message;
}

class InvoicesApi {
  InvoicesApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('invoices.php');

  final http.Client _client;
  final AuthSession _session;

  Future<List<Invoice>> fetchInvoices() async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            _endpoint,
            headers: _session.authorizationHeaders,
          )
          .timeout(
            const Duration(seconds: 10),
          );
    } on TimeoutException {
      throw const InvoicesApiException(
          'The connection to the server timed out.');
    } on http.ClientException {
      throw const InvoicesApiException(
        'Unable to connect to the invoice server. Ensure Apache and MySQL are running.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw InvoicesApiException(
        message is String ? message : 'Unable to load the invoice list.',
      );
    }

    final data = decoded['data'];
    if (data is! List) {
      throw const InvoicesApiException(
          'The invoice list from the server is invalid.');
    }

    return data.map(_parseInvoice).toList(growable: false);
  }

  Future<List<Invoice>> fetchAdminInvoices() => fetchInvoices();

  Future<Invoice> markInvoicePaid(String invoiceId) async {
    late final http.Response response;
    try {
      response = await _client
          .post(
            _endpoint,
            headers: {
              'Content-Type': 'application/json',
              ..._session.authorizationHeaders,
            },
            body: jsonEncode({
              'action': 'mark_paid',
              'invoice_id': invoiceId,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const InvoicesApiException(
        'The connection to the server timed out.',
      );
    } on http.ClientException {
      throw const InvoicesApiException(
        'Unable to connect to the invoice server. Ensure Apache and MySQL are running.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw InvoicesApiException(
        message is String
            ? message
            : 'Unable to update the payment status.',
      );
    }
    return _parseInvoice(decoded['data']);
  }

  Future<Invoice> createInvoice({
    required String invoiceNo,
    required String orderId,
    required String date,
    required double amount,
  }) async {
    late final http.Response response;
    try {
      response = await _client
          .post(
            _endpoint,
            headers: {
              'Content-Type': 'application/json',
              ..._session.authorizationHeaders,
            },
            body: jsonEncode({
              'invoice_no': invoiceNo.trim(),
              'order_id': orderId,
              'date': date,
              'amount': amount,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const InvoicesApiException(
          'The connection to the server timed out.');
    } on http.ClientException {
      throw const InvoicesApiException(
        'Unable to connect to the invoice server. Ensure Apache and MySQL are running.',
      );
    }

    final decoded = _decodeResponse(response);

    if (response.statusCode != 201 || decoded['success'] != true) {
      final message = decoded['message'];
      throw InvoicesApiException(
        message is String ? message : 'Unable to submit the invoice.',
      );
    }

    return _parseInvoice(decoded['data']);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const InvoicesApiException(
          'The server returned an invalid response.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const InvoicesApiException('The server response format is invalid.');
    }
    return decoded;
  }

  Invoice _parseInvoice(dynamic data) {
    if (data is! Map<String, dynamic> ||
        data['id'] is! String ||
        data['invoice_no'] is! String ||
        data['order_ref'] is! String ||
        data['date'] is! String ||
        data['amount'] is! num ||
        data['status'] is! String) {
      throw const InvoicesApiException(
          'Invoice information from the server is incomplete.');
    }
    return Invoice(
      id: data['id'] as String,
      invoiceNo: data['invoice_no'] as String,
      orderRef: data['order_ref'] as String,
      date: data['date'] as String,
      amount: (data['amount'] as num).toDouble(),
      status: data['status'] as String,
      companyId: (data['company_id'] as num?)?.toInt(),
      companyName: data['company_name'] as String?,
      registrationNo: data['registration_no'] as String?,
      category: data['category'] as String?,
      agency: data['agency'] as String?,
    );
  }
}
