import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/services/notifications_api.dart';

void main() {
  group('NotificationsApi', () {
    test('fetchNotifications parses notification list', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, endsWith('/notifications.php'));
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 1,
                'title': 'Pelawaan baharu',
                'body': 'Pelawaan kertas A4 dibuka.',
                'time': 'Baru sebentar tadi',
                'unread': true,
              },
            ],
          }),
          200,
        );
      });

      final api = NotificationsApi(client: client);
      final items = await api.fetchNotifications();

      expect(items, hasLength(1));
      expect(items.first.id, 1);
      expect(items.first.title, 'Pelawaan baharu');
      expect(items.first.unread, isTrue);
    });

    test('markAsRead sends single id or mark_all payload', () async {
      final List<dynamic> payloads = [];
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        payloads.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response(jsonEncode({'success': true}), 200);
      });

      final api = NotificationsApi(client: client);
      await api.markAsRead(id: 5);
      await api.markAsRead(markAll: true);

      expect(payloads[0], {'id': 5});
      expect(payloads[1], {'mark_all': true});
    });

    test('throws NotificationsApiException on server error', () async {
      final client = MockClient((_) async {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Unauthorized'}),
          401,
        );
      });

      final api = NotificationsApi(client: client);
      expect(
        () => api.fetchNotifications(),
        throwsA(isA<NotificationsApiException>()),
      );
    });
  });
}