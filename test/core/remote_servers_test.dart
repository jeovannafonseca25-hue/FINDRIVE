import 'dart:convert';

import 'package:findrive/core/di/app_dependencies.dart';
import 'package:findrive/core/network/api_client.dart';
import 'package:findrive/core/network/api_exception.dart';
import 'package:findrive/core/session/session.dart';
import 'package:findrive/core/session/session_store.dart';
import 'package:findrive/scenes/goal_calculator/server_goal_calculator.dart';
import 'package:findrive/scenes/login/server_login.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  group('ApiClient', () {
    test('expired token clears the session and calls onSessionExpired',
        () async {
      final store = InMemorySessionStore(
        const Session(token: 'old', userId: 1, email: 'a@b.c', name: 'A'),
      );
      var expiredCalls = 0;
      final api = ApiClient(
        sessionStore: store,
        baseUrl: 'http://api',
        httpClient: MockClient((_) async => _json('jwt expired', 401)),
      )..onSessionExpired = () => expiredCalls++;

      await expectLater(
        api.patch('/goals/1', {'x': 1}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having(
                (e) => e.message,
                'message',
                'sua sessão expirou. Entre de novo.',
              ),
        ),
      );
      expect(store.current, isNull);
      expect(expiredCalls, 1);
    });
  });

  group('RemoteServerLogin', () {
    test('saves the session returned by /login', () async {
      final store = InMemorySessionStore();
      final api = ApiClient(
        sessionStore: store,
        baseUrl: 'http://api',
        httpClient: MockClient((request) async {
          expect(request.url.path, '/login');
          expect(jsonDecode(request.body)['email'], 'carlos@findrive.dev');
          return _json({
            'accessToken': 'jwt',
            'user': {'id': 1, 'email': 'carlos@findrive.dev', 'name': 'Carlos'},
          });
        }),
      );

      await RemoteServerLogin(api)
          .fetchLogin(email: ' Carlos@Findrive.dev ', password: '123456');

      expect(store.current?.token, 'jwt');
      expect(store.current?.userId, 1);
    });

    test('translates wrong password into Portuguese', () async {
      final api = ApiClient(
        sessionStore: InMemorySessionStore(),
        baseUrl: 'http://api',
        httpClient: MockClient((_) async => _json('Incorrect password', 400)),
      );

      expect(
        () => RemoteServerLogin(api).fetchLogin(email: 'a@b.c', password: 'x'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'E-mail ou senha incorretos.',
          ),
        ),
      );
    });
  });

  group('RemoteServerGoalCalculator', () {
    test(
      'reads by userId with the token and patches the same record',
      () async {
        final requests = <http.Request>[];
        final store = InMemorySessionStore(
          const Session(token: 'jwt', userId: 7, email: 'a@b.c', name: 'A'),
        );
        final deps = AppDependencies(
          sessionStore: store,
          apiClient: ApiClient(
            sessionStore: store,
            baseUrl: 'http://api',
            httpClient: MockClient((request) async {
              requests.add(request);
              if (request.method == 'GET') {
                return _json([
                  {
                    'id': 3,
                    'userId': 7,
                    'targetMonthlyNetIncome': 4500,
                    'householdFixedCosts': 2100,
                    'vehicleFixedCosts': 2720,
                    'workingDaysPerMonth': 22,
                    'maintenanceRetentionRate': 0.1,
                    'fuelExpenseRate': 0.24,
                  },
                ]);
              }
              return _json(jsonDecode(request.body) as Object);
            }),
          ),
        );
        final server = RemoteServerGoalCalculator(deps);

        final goal = await server.fetchCurrentSettings();
        await server.saveSettings(goal.copyWith(householdFixedCosts: 2300));

        expect(requests.first.url.queryParameters['userId'], '7');
        expect(requests.first.headers['Authorization'], 'Bearer jwt');
        expect(requests.last.method, 'PATCH');
        expect(requests.last.url.path, '/goals/3');
        expect(jsonDecode(requests.last.body)['householdFixedCosts'], 2300);
      },
    );
  });
}
