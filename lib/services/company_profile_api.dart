import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'auth_session.dart';
//adding a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

class CompanyProfileApi {
  CompanyProfileApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('company_profile.php');

  final http.Client _client;
  final AuthSession _session;

  Future<CompanyProfile> fetchProfile() async {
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
      throw const FormatException('Invalid response from company profile API');
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Company profile API response has no data');
    }

    return CompanyProfile.fromJson(data);
  }
  // ADDED: Fetch all company profiles for admin view
Future<List<CompanyProfile>> fetchAllProfiles() async {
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
      throw const FormatException('Invalid response from company profile API');
    }

    final data = decoded['data'];
    if (data is! List) {
      throw const FormatException('Company profile API response has no list');
    }

    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid company profile in API response');
      }
      return CompanyProfile.fromJson(item);
    }).toList(growable: false);
  }
}