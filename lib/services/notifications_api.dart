// ADDED: API client for fetching and marking supplier notifications as read
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/app_models.dart';
import 'api_config.dart';
import 'auth_session.dart';

class NotificationsApiException implements Exception {
  final String message;

  const NotificationsApiException(this.message);

  @override
  String toString() => message;
}

class NotificationsApi {
  NotificationsApi({http.Client? client, AuthSession? session})
      : _client = client ?? http.Client(),
        _session = session ?? AuthSession.instance;

  static final Uri _endpoint = ApiConfig.uri('notifications.php');

  final http.Client _client;
  final AuthSession _session;

  Future<List<AppNotification>> fetchNotifications() async {
    late final http.Response response;
    try {
      response = await _client
          .get(
            _endpoint,
            headers: _session.authorizationHeaders,
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const NotificationsApiException(
        'The connection to the server timed out.',
      );
    } on http.ClientException {
      throw const NotificationsApiException(
        'Unable to connect to the notification server.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw NotificationsApiException(
        message is String ? message : 'Failed to load notifications.',
      );
    }

    final rawList = decoded['data'];
    if (rawList is! List) {
      throw const NotificationsApiException('Notification data format is invalid.');
    }

    final items = <AppNotification>[];
    for (final entry in rawList) {
      if (entry is Map<String, dynamic>) {
        items.add(AppNotification.fromJson(entry));
      }
    }
    return items;
  }

  Future<void> markAsRead({int? id, bool markAll = false}) async {
    late final http.Response response;
    try {
      final payload = markAll ? {'mark_all': true} : {'id': id};
      response = await _client
          .post(
            _endpoint,
            headers: {
              ..._session.authorizationHeaders,
              'Content-Type': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));
    } on TimeoutException {
      throw const NotificationsApiException(
        'The connection to the server timed out.',
      );
    } on http.ClientException {
      throw const NotificationsApiException(
        'Unable to update notification status.',
      );
    }

    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded['success'] != true) {
      final message = decoded['message'];
      throw NotificationsApiException(
        message is String ? message : 'Failed to update notifications.',
      );
    }
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    late final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const NotificationsApiException(
        'The server returned an invalid response.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const NotificationsApiException('The server response format is invalid.');
    }
    return decoded;
  }
}