import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fe_mobile/core/network/api_client.dart';
import 'package:fe_mobile/core/network/api_exception.dart';
import 'package:fe_mobile/features/invoks_ai/models/ai_message.dart';
import 'package:fe_mobile/features/invoks_ai/models/room_search_request.dart';
import 'package:fe_mobile/features/invoks_ai/repositories/invoks_ai_repository.dart';
import 'package:fe_mobile/features/invoks_ai/viewmodels/invoks_ai_controller.dart';
import 'package:fe_mobile/features/invoks_ai/views/screens/invoks_ai_page.dart';
import 'package:fe_mobile/features/home/views/screens/homepage.dart';
import 'package:fe_mobile/features/home/views/widgets/floating_ai_button.dart';

import 'fixtures/dummy_repositories.dart';

void main() {
  group('INVOKS AI Unit & Widget Tests', () {
    test('InvoksAiRepository returns filtered and sorted recommendations', () async {
      final repo = DummyInvoksAiRepository();
      final request = RoomSearchRequest(
        activityType: 'Seminar',
        participants: 25,
        date: DateTime.now().add(const Duration(days: 1)),
        startTime: const TimeOfDay(hour: 9, minute: 0),
        endTime: const TimeOfDay(hour: 11, minute: 0),
        needsItems: true,
      );

      final results = await repo.getRecommendations(request);

      expect(results, isNotEmpty);
      expect(results.first.isBestMatch, isTrue);
      expect(results.first.room.capacityMax, greaterThanOrEqualTo(25));
      expect(results.first.reasons, isNotEmpty);
    });

    test('InvoksAiController initial state has welcome and form message', () {
      final controller = InvoksAiController();

      expect(controller.messages.length, 2);
      expect(controller.messages.first.text, contains('Halo! Lagi cari ruangan?'));
      expect(controller.messages.last.type.name, 'roomSearchForm');
    });

    testWidgets('Homepage renders FloatingAiButton and navigates to INVOKS AI',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: const HomeScreen(),
          routes: {
            '/invoks-ai': (context) => const InvoksAiPage(),
          },
        ),
      );

      // Verify Floating AI Button is present
      expect(find.byType(FloatingAiButton), findsOneWidget);
      expect(find.text('Invoks AI'), findsOneWidget);
      expect(find.byIcon(Icons.auto_awesome), findsWidgets);

      // Tap on the AI button
      await tester.tap(find.byType(FloatingAiButton));
      await tester.pumpAndSettle();

      // Verify navigated to InvoksAiPage
      expect(find.byType(InvoksAiPage), findsOneWidget);
      expect(find.text('Asisten rekomendasi ruangan'), findsOneWidget);
      expect(find.text('Cari Ruangan yang Cocok'), findsOneWidget);
    });
  });

  group('INVOKS AI API Integration Tests (MockClient)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'invoks_token': 'mock-jwt'});
    });

    test('ApiInvoksAiRepository.chatForm sends form payload and parses recommendations',
        () async {
      late Map<String, dynamic> capturedBody;
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/ai/chat');
        expect(request.headers['Authorization'], 'Bearer mock-jwt');
        capturedBody = jsonDecode(request.body) as Map<String, dynamic>;

        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Rekomendasi ruangan berhasil ditemukan',
            'data': {
              'status': 'ok',
              'slots': ['2026-12-10T09:00', '2026-12-10T10:00'],
              'recommendations': [
                {
                  'rank': 1,
                  'label': 'Paling sesuai',
                  'roomId': 12,
                  'roomCode': 'DIENG-01',
                  'name': 'dieng 01',
                  'buildingName': 'Gedung Dieng',
                  'capacityMin': 10,
                  'capacityMax': 40,
                  'imageUrl': null,
                  'facilities': ['Proyektor', 'AC'],
                  'reasons': ['Ideal untuk 25 peserta'],
                  'note': 'Pilihan efisien, tanpa ruang berlebih.',
                  'explanation': 'Ruangan dieng 01 sangat ideal untuk 25 peserta.',
                  'explanationSource': 'template',
                },
              ],
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://127.0.0.1:5000/api',
      );
      final repo = ApiInvoksAiRepository(apiClient: apiClient);

      final response = await repo.chatForm(
        RoomSearchRequest(
          activityType: 'Seminar',
          participants: 25,
          date: DateTime(2026, 12, 10),
          startTime: const TimeOfDay(hour: 9, minute: 0),
          endTime: const TimeOfDay(hour: 11, minute: 0),
          needsItems: false,
        ),
      );

      expect(capturedBody['mode'], 'form');
      expect(capturedBody['activityType'], 'seminar');
      expect(capturedBody['participantCount'], 25);
      expect(capturedBody['date'], '2026-12-10');
      expect(capturedBody['startTime'], '09:00');
      expect(capturedBody['endTime'], '11:00');

      expect(response.status, 'ok');
      expect(response.recommendations.length, 1);
      final rec = response.recommendations.first;
      expect(rec.room.numericId, 12);
      expect(rec.isBestMatch, isTrue);
      expect(rec.isTemplateExplanation, isTrue);
      expect(rec.buildingName, 'Gedung Dieng');
    });

    test('InvoksAiController maintains draft across need_more_info turns and clears on ok',
        () async {
      int callCount = 0;
      Map<String, dynamic>? secondRequestBody;

      final mockClient = MockClient((request) async {
        callCount++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (callCount == 1) {
          expect(body['mode'], 'text');
          expect(body.containsKey('draft'), isFalse);
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status': 'need_more_info',
                'missing': ['startTime', 'endTime'],
                'message': 'Jam berapa mulai dan selesainya?',
                'draft': {
                  'participantCount': 20,
                  'date': '2026-12-10',
                  'startTime': null,
                  'endTime': null,
                  'activityType': 'rapat',
                  'facilities': ['Proyektor'],
                },
              },
            }),
            200,
          );
        } else {
          secondRequestBody = body;
          return http.Response(
            jsonEncode({
              'success': true,
              'message': 'Rekomendasi ruangan berhasil ditemukan',
              'data': {
                'status': 'ok',
                'slots': ['2026-12-10T09:00'],
                'recommendations': [
                  {
                    'rank': 1,
                    'label': 'Paling sesuai',
                    'roomId': 12,
                    'roomCode': 'DIENG-01',
                    'name': 'dieng 01',
                    'buildingName': 'Gedung Dieng',
                    'capacityMin': 10,
                    'capacityMax': 40,
                    'imageUrl': null,
                    'facilities': ['Proyektor'],
                    'reasons': ['Ideal untuk 20 peserta'],
                    'note': 'Pilihan efisien.',
                    'explanation': 'Cocok untuk rapat 20 peserta.',
                    'explanationSource': 'ai',
                  },
                ],
              },
            }),
            200,
          );
        }
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://127.0.0.1:5000/api',
      );
      final controller = InvoksAiController(
        repository: ApiInvoksAiRepository(apiClient: apiClient),
      );

      await controller.sendUserMessage('Butuh ruang rapat 20 orang besok');
      expect(controller.currentDraft, isNotNull);
      expect(controller.currentDraft!.participantCount, 20);
      expect(controller.messages.last.text, 'Jam berapa mulai dan selesainya?');

      await controller.sendUserMessage('jam 9 sampai jam 10');
      expect(secondRequestBody, isNotNull);
      expect(secondRequestBody!['draft']['participantCount'], 20);
      expect(secondRequestBody!['draft']['activityType'], 'rapat');
      expect(controller.currentDraft, isNull);
      expect(
        controller.messages.last.type,
        AiMessageType.roomRecommendationResult,
      );
    });

    test('InvoksAiController handles ai_unavailable and 429 rate limit', () async {
      int callCount = 0;
      final mockClient = MockClient((request) async {
        callCount++;
        if (callCount == 1) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status': 'ai_unavailable',
                'message': 'Layanan asisten AI sedang tidak tersedia.',
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'message':
                'Batas penggunaan asisten hari ini sudah tercapai. Silakan isi form untuk mencari ruangan.',
          }),
          429,
        );
      });

      final controller = InvoksAiController(
        repository: ApiInvoksAiRepository(
          apiClient: ApiClient(
            client: mockClient,
            baseUrl: 'http://127.0.0.1:5000/api',
          ),
        ),
      );

      await controller.sendUserMessage('Carikan ruang');
      expect(controller.isTextInputDisabled, isFalse);
      expect(
        controller.messages.last.text,
        'Layanan asisten AI sedang tidak tersedia.',
      );

      await controller.sendUserMessage('Coba lagi');
      expect(controller.isTextInputDisabled, isTrue);
      expect(
        controller.messages.last.text,
        contains('Batas penggunaan asisten hari ini sudah tercapai'),
      );
    });

    test('ApiClient per-request timeout override triggers TimeoutException',
        () async {
      final mockClient = MockClient((request) async {
        await Future<void>.delayed(const Duration(milliseconds: 120));
        return http.Response('{"success":true,"data":{}}', 200);
      });

      final apiClient = ApiClient(
        client: mockClient,
        baseUrl: 'http://127.0.0.1:5000/api',
      );
      expect(apiClient.timeout, const Duration(seconds: 15));

      await expectLater(
        () => apiClient.post(
          '/ai/chat',
          body: {'mode': 'text', 'text': 'test'},
          timeout: const Duration(milliseconds: 20),
        ),
        throwsA(isA<ApiException>()),
      );
    });

    testWidgets('InvoksAiPage disables chat input after 429 response',
        (tester) async {
      final mockClient = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'message': 'Batas penggunaan asisten hari ini sudah tercapai.',
          }),
          429,
        );
      });

      final controller = InvoksAiController(
        repository: ApiInvoksAiRepository(
          apiClient: ApiClient(
            client: mockClient,
            baseUrl: 'http://127.0.0.1:5000/api',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: InvoksAiPage(controller: controller),
        ),
      );

      final textFieldFinder = find.byType(TextField).last;
      await tester.enterText(textFieldFinder, 'Butuh ruangan');
      await tester.tap(find.byIcon(Icons.arrow_upward));
      await tester.pumpAndSettle();

      expect(controller.isTextInputDisabled, isTrue);
      final textField = tester.widget<TextField>(textFieldFinder);
      expect(textField.enabled, isFalse);
      expect(
        find.text('Batas penggunaan asisten hari ini sudah tercapai.'),
        findsOneWidget,
      );
    });

    test('Two different text messages trigger POST /api/ai/chat with distinct replies and draft',
        () async {
      final capturedRequests = <Map<String, dynamic>>[];
      final mockClient = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/ai/chat');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        capturedRequests.add(body);

        if (capturedRequests.length == 1) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'status': 'need_more_info',
                'missing': ['date', 'startTime', 'endTime'],
                'message': 'Untuk tanggal berapa ruangannya dibutuhkan?',
                'draft': {
                  'participantCount': 15,
                  'date': null,
                  'startTime': null,
                  'endTime': null,
                  'activityType': null,
                  'facilities': [],
                },
              },
            }),
            200,
          );
        }

        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'status': 'need_more_info',
              'missing': ['startTime', 'endTime'],
              'message': 'Jam berapa mulai dan selesainya?',
              'draft': {
                'participantCount': 15,
                'date': '2026-12-10',
                'startTime': null,
                'endTime': null,
                'activityType': null,
                'facilities': [],
              },
            },
          }),
          200,
        );
      });

      final controller = InvoksAiController(
        repository: ApiInvoksAiRepository(
          apiClient: ApiClient(
            client: mockClient,
            baseUrl: 'http://127.0.0.1:5000/api',
          ),
        ),
      );

      await controller.sendUserMessage('cariin yang bagus untuk 15 orang');
      final firstReply = controller.messages.last.text;

      await controller.sendUserMessage('tanggal 10 Desember 2026');
      final secondReply = controller.messages.last.text;

      expect(capturedRequests.length, 2);
      expect(capturedRequests[0]['mode'], 'text');
      expect(capturedRequests[0].containsKey('draft'), isFalse);
      expect(capturedRequests[1]['mode'], 'text');
      expect(capturedRequests[1]['draft']['participantCount'], 15);
      expect(firstReply, isNot(equals(secondReply)));
      expect(firstReply, isNot(contains('Terima kasih informasinya')));
      expect(secondReply, isNot(contains('Terima kasih informasinya')));
    });
  });
}
