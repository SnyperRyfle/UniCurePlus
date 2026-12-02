import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:findprocurement/screens/notifications_screen.dart';
import 'package:findprocurement/services/notifications_api.dart';

void main() {
  testWidgets('NotificationsScreen renders items and marks as read on tap',
      (tester) async {
    var markedId = 0;
    final client = MockClient((request) async {
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {
                'id': 7,
                'title': 'Pesanan diterima',
                'body': 'PO-2026-001 telah dijana.',
                'time': '10 min lalu',
                'unread': true,
              },
            ],
          }),
          200,
        );
      }

      final body = jsonDecode(request.body) as Map<String, dynamic>;
      markedId = (body['id'] as num?)?.toInt() ?? 0;
      return http.Response(jsonEncode({'success': true}), 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          notificationsApi: NotificationsApi(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pesanan diterima'), findsOneWidget);
    expect(find.text('Tandakan semua dibaca'), findsOneWidget);

    await tester.tap(find.text('Pesanan diterima'));
    await tester.pumpAndSettle();

    expect(markedId, 7);
    expect(find.text('Tandakan semua dibaca'), findsNothing);
  });

  testWidgets('NotificationsScreen shows empty state when no notifications',
      (tester) async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({'success': true, 'data': []}),
        200,
      );
    });

    await tester.pumpWidget(
      MaterialApp(
        home: NotificationsScreen(
          notificationsApi: NotificationsApi(client: client),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tiada notifikasi'), findsOneWidget);
  });
}