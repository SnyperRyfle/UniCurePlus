import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'auth_session.dart';
//adding a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

class TendersApiException implements Exception {
  final String message;

  const TendersApiException(this.message);

  @override
  String toString() => message;
}

class TendersApi {
  TendersApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('tenders.php');

  final http.Client _client;
  final AuthSession _session;

  Future<List<Tender>> fetchTenders() async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            _endpoint,
            headers: _session.authorizationHeaders,
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const TendersApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const TendersApiException(
        'Tidak dapat menyambung ke server tawaran. Pastikan Apache dan MySQL berjalan.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw TendersApiException(
        message is String ? message : 'Senarai tawaran tidak dapat dimuat.',
      );
    }

    final data = decoded['data'];
    if (data is! List) {
      throw const TendersApiException(
        'Senarai tawaran daripada server tidak sah.',
      );
    }

    return data.map(_parseTender).toList(growable: false);
  }

  Future<List<Tender>> fetchAdminTenders() => fetchTenders();

  Future<Tender> evaluateTender({
    required String tenderId,
    required String status,
  }) async {
    final response = await _client
        .post(
          _endpoint,
          headers: {
            'Content-Type': 'application/json',
            ..._session.authorizationHeaders,
          },
          body: jsonEncode({
            'action': 'evaluate',
            'tender_id': tenderId,
            'status': status,
          }),
        )
        .timeout(const Duration(seconds: 10));

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw TendersApiException(
        message is String ? message : 'Keputusan tawaran tidak dapat disimpan.',
      );
    }

    return _parseTender(decoded['data']);
  }

  Future<Tender> submitTender({
    required String invitationId,
    required double amount,
    String status = 'Dihantar',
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
              'invitation_id': invitationId.trim(),
              'amount': amount,
              'status': status,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const TendersApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const TendersApiException(
        'Tidak dapat menyambung ke server tawaran. Pastikan Apache dan MySQL berjalan.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 201 || decoded['success'] != true) {
      final message = decoded['message'];
      throw TendersApiException(
        message is String ? message : 'Tawaran tidak dapat dihantar.',
      );
    }

    return _parseTender(decoded['data']);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const TendersApiException(
        'Server memulangkan jawapan yang tidak sah.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const TendersApiException('Format jawapan server tidak sah.');
    }
    return decoded;
  }

  Tender _parseTender(dynamic data) {
    if (data is! Map<String, dynamic> ||
        data['id'] is! String ||
        data['title'] is! String ||
        data['amount'] is! num ||
        data['status'] is! String) {
      throw const TendersApiException(
        'Maklumat tawaran daripada server tidak lengkap.',
      );
    }
    final rawDate = data['submitted_date'];
    return Tender(
      id: data['id'] as String,
      title: data['title'] as String,
      invitationId: data['invitation_id'] as String?,
      submittedDate:
          rawDate is String && rawDate.trim().isNotEmpty ? rawDate : '-',
      amount: (data['amount'] as num).toDouble(),
      status: data['status'] as String,
      companyId: (data['company_id'] as num?)?.toInt(),
      companyName: data['company_name'] as String?,
      registrationNo: data['registration_number'] as String?,
      category: data['category'] as String?,
      agency: data['agency'] as String?,
      hasOrder: data['has_order'] == true ||
          data['has_order'] == 1 ||
          data['has_order'] == '1',
    );
  }
}
