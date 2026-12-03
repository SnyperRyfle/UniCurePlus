import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'auth_session.dart';
//adding a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

class InvitationsApiException implements Exception {
  final String message;

  const InvitationsApiException(this.message);

  @override 
  String toString() => message;
}

class InvitationsApi {
  InvitationsApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('invitations.php');
  final http.Client _client;
  final AuthSession _session;

  Future<List<Invitation>> fetchInvitations() async {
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
      throw const FormatException('Invalid response from invitations API');
    }

    final data = decoded['data'];
    if (data is! List) {
      throw const FormatException('Invitations API response has no list');
    }

    return data.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid invitation in API response');
      }
      return Invitation.fromJson(item);
    }).toList(growable: false);
  }
  // ADDED: Semantic alias for AdminInvitationsScreen
  Future<List<Invitation>> fetchAdminInvitations() => fetchInvitations();

  // ADDED: Sends POST { action: 'create', ... } to invitations.php and returns the new Invitation
  Future<Invitation> createInvitation({
    required String title,
    required String agency,
    required String location,
    required String closingDate,
    required List<int> companyIds,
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
              'action': 'create',
              'title': title.trim(),
              'agency': agency.trim(),
              'location': location.trim(),
              'closing_date': closingDate.trim(),
              'company_ids': companyIds,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const InvitationsApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const InvitationsApiException(
        'Tidak dapat menyambung ke server pelawaan.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 201 || decoded['success'] != true) {
      final message = decoded['message'];
      throw InvitationsApiException(
        message is String ? message : 'Pelawaan tidak dapat diterbitkan.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const InvitationsApiException(
        'Maklumat pelawaan daripada server tidak lengkap.',
      );
    }
    return Invitation.fromJson(data);
  }

  // ADDED: Sends POST { action: 'close', invitation_id } to close an open invitation
  Future<Invitation> closeInvitation(String invitationId) async {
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
              'action': 'close',
              'invitation_id': invitationId.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const InvitationsApiException(
        'Sambungan ke server mengambil masa terlalu lama.',
      );
    } on http.ClientException {
      throw const InvitationsApiException(
        'Tidak dapat menyambung ke server pelawaan.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw InvitationsApiException(
        message is String ? message : 'Pelawaan tidak dapat ditutup.',
      );
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const InvitationsApiException(
        'Maklumat pelawaan daripada server tidak lengkap.',
      );
    }
    return Invitation.fromJson(data);
  }

  // ADDED: Shared JSON decoder & validator for createInvitation / closeInvitation
  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const InvitationsApiException(
        'Server memulangkan jawapan yang tidak sah.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const InvitationsApiException('Format jawapan server tidak sah.');
    }
    return decoded;
  }
}