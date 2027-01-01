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
        'The connection to the server timed out.',
      );
    } on http.ClientException {
      throw const DashboardApiException(
        'Unable to connect to the dashboard. Ensure Apache and MySQL are running.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw DashboardApiException(
        message is String ? message : 'Unable to load the dashboard.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const DashboardApiException(
        'Dashboard data from the server is invalid.',
      );
    }

    try {
      return DashboardSummary.fromJson(data);
    } on FormatException {
      throw const DashboardApiException(
        'Dashboard data from the server is incomplete.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const DashboardApiException(
        'The server returned an invalid response.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const DashboardApiException('The server response format is invalid.');
    }
    return decoded;
  }
}
