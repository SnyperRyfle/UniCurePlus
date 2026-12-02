import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'auth_session.dart';
//adding a centralized API base URL configuration supporting --dart-define overrides
import 'api_config.dart';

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
}