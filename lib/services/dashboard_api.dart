import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/dashboard_summary.dart';
import 'auth_session.dart';
//importing a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

class DashboardApiException implements Exception {
  final String message;

  const DashboardApiException(this.message);

  @override
  String toString() => message;
}

class DashboardApi {
  DashboardApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('dashboard.php');

  final http.Client _client;
  final AuthSession _session;

  Future<DashboardSummary> fetchDashboardSummary() async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            _endpoint,
            headers: _session.authorizationHeaders,
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const DashboardApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const DashboardApiException(
        'Tidak dapat menyambung ke dashboard. Pastikan Apache dan MySQL berjalan.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw DashboardApiException(
        message is String ? message : 'Dashboard tidak dapat dimuat.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const DashboardApiException(
        'Data dashboard daripada server tidak sah.',
      );
    }

    try {
      return DashboardSummary.fromJson(data);
    } on FormatException {
      throw const DashboardApiException(
        'Data dashboard daripada server tidak lengkap.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const DashboardApiException(
        'Server memulangkan jawapan yang tidak sah.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const DashboardApiException('Format jawapan server tidak sah.');
    }
    return decoded;
  }
}
