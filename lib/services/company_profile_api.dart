import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'api_config.dart';
import 'auth_session.dart';

class CompanyProfileApiException implements Exception {
  final String message;

  const CompanyProfileApiException(this.message);

  @override
  String toString() => message;
}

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

  // ADDED: Register a new supplier company + supplier login account (admin only)
  Future<CompanyProfile> registerVendor({
    required String name,
    required String registrationNo,
    required String category,
    required String email,
    required String phone,
    required String address,
    required String username,
    required String password,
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
          'action': 'register_vendor',
          'name': name.trim(),
          'registration_no': registrationNo.trim(),
          'category': category.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'address': address.trim(),
          'username': username.trim(),
          'password': password,
        }),
      )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const CompanyProfileApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const CompanyProfileApiException(
        'Tidak dapat menyambung ke server pendaftaran pembekal.',
      );
    }

    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const CompanyProfileApiException(
        'Server memulangkan jawapan yang tidak sah.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const CompanyProfileApiException('Format jawapan server tidak sah.');
    }

    if (response.statusCode != 201 || decoded['success'] != true) {
      final message = decoded['message'];
      throw CompanyProfileApiException(
        message is String ? message : 'Pendaftaran pembekal tidak berjaya.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const CompanyProfileApiException(
        'Maklumat pembekal daripada server tidak lengkap.',
      );
    }
    return CompanyProfile.fromJson(data);
  }
  //adding an update vendor action from the admin side
  Future<CompanyProfile> updateVendor({
    required int companyId,
    required String category,
    required String email,
    required String phone,
    required String address,
    String newPassword = '',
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
          'action': 'update_vendor',
          'company_id': companyId,
          'category': category.trim(),
          'email': email.trim(),
          'phone': phone.trim(),
          'address': address.trim(),
          if (newPassword.isNotEmpty) 'new_password': newPassword,
        }),
      )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const CompanyProfileApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const CompanyProfileApiException(
        'Tidak dapat menyambung ke server kemaskini pembekal.',
      );
    }

    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const CompanyProfileApiException(
        'Server memulangkan jawapan yang tidak sah.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const CompanyProfileApiException('Format jawapan server tidak sah.');
    }

    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw CompanyProfileApiException(
        message is String ? message : 'Kemaskini pembekal tidak berjaya.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const CompanyProfileApiException(
        'Maklumat pembekal dari server tidak lengkap.',
      );
    }
    return CompanyProfile.fromJson(data);
  }
}