import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/core/storage/token_storage.dart';
import 'package:fe_mobile/features/booking_history/views/screens/booking_history_detail.dart';
import 'package:fe_mobile/features/notification/models/notification_model.dart';
import 'package:fe_mobile/features/notification/repositories/notification_repository.dart';
import 'package:fe_mobile/features/notification/viewmodels/notification_controller.dart';
import 'package:fe_mobile/features/notification/views/screens/notification_page.dart';
import 'package:fe_mobile/main.dart';

Map<String, dynamic> _sampleNotifJson({
  int id = 1,
  String type = 'room_booking_created',
  bool isRead = false,
  String? referenceType = 'room_booking',
  int? referenceId = 42,
}) =>
    {
      'id': id,
      'userId': 5,
      'type': type,
      'title': 'Peminjaman Ruangan Diajukan',
      'message': 'Booking RB-20261208-ABCD berhasil dibuat.',
      'referenceType': referenceType,
      'referenceId': referenceId,
      'isRead': isRead,
      'readAt': isRead ? '2026-12-06T12:00:00.000Z' : null,
      'createdAt': '2026-12-06T10:00:00.000Z',
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'invoks_token': 'jwt-token'});
    ApiClient.globalOnUnauthorized = null;
    NotificationController.clearUnreadCount();
  });

  group('NotificationModel & Timezone Formatting', () {
    test('parses full payload, null fields, and unknown types safely', () {
      final full = NotificationListResult.fromJson({
        'notifications': [
          _sampleNotifJson(id: 1, type: 'room_booking_created'),
          _sampleNotifJson(
            id: 2,
            type: 'unknown_future_type',
            referenceType: null,
            referenceId: null,
          ),
        ],
        'unreadCount': 5,
        'pagination': {'total': 12, 'limit': 20, 'offset': 0},
      });

      expect(full.unreadCount, 5);
      expect(full.pagination.total, 12);
      expect(full.notifications.length, 2);
      expect(full.notifications[0].numericId, 1);
      expect(full.notifications[0].referenceType, 'room_booking');
      expect(full.notifications[1].type, 'unknown_future_type');
      expect(full.notifications[1].referenceType, isNull);
      expect(full.notifications[1].referenceId, isNull);
    });

    test('formatNotificationTimeWib formats relative and WIB dates', () {
      final now = DateTime.utc(2026, 12, 6, 12, 0, 0);
      expect(
        formatNotificationTimeWib(DateTime.utc(2026, 12, 6, 11, 59, 30),
            nowUtc: now),
        'Baru saja',
      );
      expect(
        formatNotificationTimeWib(DateTime.utc(2026, 12, 6, 11, 45, 0),
            nowUtc: now),
        '15 menit lalu',
      );
      expect(
        formatNotificationTimeWib(DateTime.utc(2026, 12, 4, 10, 0, 0),
            nowUtc: now),
        '04/12/2026 17:00 WIB',
      );
    });
  });

  group('ApiNotificationRepository & NotificationController', () {
    test('fetch sends isRead, limit, and offset query params', () async {
      Uri? capturedUri;
      final mockClient = MockClient((request) async {
        capturedUri = request.url;
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'notifications': [_sampleNotifJson()],
              'unreadCount': 1,
              'pagination': {'total': 1, 'limit': 10, 'offset': 5},
            },
          }),
          200,
        );
      });

      final repo = ApiNotificationRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final res = await repo.fetch(isRead: false, limit: 10, offset: 5);
      expect(capturedUri?.path, '/api/notifications');
      expect(capturedUri?.queryParameters['isRead'], 'false');
      expect(capturedUri?.queryParameters['limit'], '10');
      expect(capturedUri?.queryParameters['offset'], '5');
      expect(res.unreadCount, 1);
    });

    test('optimistic markRead rolls back on failure and succeeds on 200',
        () async {
      var failPatch = true;
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'notifications': [_sampleNotifJson(id: 7, isRead: false)],
                'unreadCount': 3,
                'pagination': {'total': 1, 'limit': 20, 'offset': 0},
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/notifications/7/read') {
          if (failPatch) {
            return http.Response(
              jsonEncode({'success': false, 'message': 'Gagal update'}),
              500,
            );
          }
          return http.Response(
            jsonEncode({
              'success': true,
              'data': _sampleNotifJson(id: 7, isRead: true),
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ApiNotificationRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = NotificationController(repository: repo);
      await controller.loadInitial();
      expect(notificationUnreadCountNotifier.value, 3);

      // Fail -> rollback
      final okFail =
          await controller.markReadOptimistic(controller.notifications.first);
      expect(okFail, isFalse);
      expect(controller.notifications.first.isRead, isFalse);
      expect(notificationUnreadCountNotifier.value, 3);
      expect(controller.actionError, 'Gagal update');

      // Success
      failPatch = false;
      final okSuccess =
          await controller.markReadOptimistic(controller.notifications.first);
      expect(okSuccess, isTrue);
      expect(controller.notifications.first.isRead, isTrue);
      expect(notificationUnreadCountNotifier.value, 2);
    });

    test('markAllRead updates all items and clears badge, and logout clears badge',
        () async {
      final mockClient = MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'notifications': [
                  _sampleNotifJson(id: 1, isRead: false),
                  _sampleNotifJson(id: 2, isRead: false),
                ],
                'unreadCount': 2,
                'pagination': {'total': 2, 'limit': 20, 'offset': 0},
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/notifications/read-all') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'success': true},
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ApiNotificationRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      await NotificationController.refreshUnreadCount(
        repository: repo,
        tokenStorage: TokenStorage(),
      );
      expect(notificationUnreadCountNotifier.value, 2);

      final controller = NotificationController(repository: repo);
      await controller.loadInitial();
      expect(await controller.markAllRead(), isTrue);
      expect(controller.notifications.every((n) => n.isRead), isTrue);
      expect(notificationUnreadCountNotifier.value, 0);

      // Badge populated then cleared on global 401
      notificationUnreadCountNotifier.value = 4;
      configureGlobalUnauthorizedHandler(
        tokenStorage: TokenStorage(),
        navigatorKey: GlobalKey<NavigatorState>(),
      );
      await ApiClient.globalOnUnauthorized?.call();
      expect(notificationUnreadCountNotifier.value, 0);
    });

    test('ignores stale notification responses', () async {
      final c1 = Completer<http.Response>();
      final c2 = Completer<http.Response>();
      var call = 0;

      final mockClient = MockClient((request) {
        call++;
        return call == 1 ? c1.future : c2.future;
      });

      final repo = ApiNotificationRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = NotificationController(repository: repo);

      final f1 = controller.loadInitial(force: true);
      await Future<void>.delayed(Duration.zero);
      final f2 = controller.loadInitial(force: true);
      await Future<void>.delayed(Duration.zero);

      c2.complete(http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'notifications': [_sampleNotifJson(id: 99)],
            'unreadCount': 1,
            'pagination': {'total': 1, 'limit': 20, 'offset': 0},
          },
        }),
        200,
      ));
      await f2;

      c1.complete(http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'notifications': [_sampleNotifJson(id: 1)],
            'unreadCount': 9,
            'pagination': {'total': 1, 'limit': 20, 'offset': 0},
          },
        }),
        200,
      ));
      await f1;

      expect(controller.notifications.single.numericId, 99);
      expect(notificationUnreadCountNotifier.value, 1);
    });
  });

  group('NotificationPage Navigation', () {
    testWidgets('tapping notification marks read and navigates to detail',
        (tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/notifications') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'notifications': [
                  _sampleNotifJson(
                    id: 11,
                    type: 'room_booking_created',
                    referenceType: 'room_booking',
                    referenceId: 42,
                  ),
                ],
                'unreadCount': 1,
                'pagination': {'total': 1, 'limit': 20, 'offset': 0},
              },
            }),
            200,
          );
        }
        if (request.url.path == '/api/notifications/11/read') {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': _sampleNotifJson(id: 11, isRead: true),
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final repo = ApiNotificationRepository(
        apiClient: ApiClient(
          baseUrl: 'http://localhost:5000/api',
          client: mockClient,
        ),
      );
      final controller = NotificationController(repository: repo);

      await tester.pumpWidget(
        MaterialApp(
          home: NotificationPage(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Peminjaman Ruangan Diajukan'), findsOneWidget);

      await tester.tap(find.text('Peminjaman Ruangan Diajukan'));
      await tester.pumpAndSettle();

      expect(find.byType(BookingHistoryDetailScreen), findsOneWidget);
      expect(controller.notifications.first.isRead, isTrue);
    });
  });
}
