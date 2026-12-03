import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:usps_v3_sdk/usps_v3_sdk.dart';

void main() {
  group('UspsHttpTransport', () {
    test('refreshes token once on 401 and retries request', () async {
      var tokenCount = 0;
      var apiCount = 0;

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/oauth2/v3/token') {
          tokenCount++;
          return http.Response(
            jsonEncode({
              'access_token': 'token-$tokenCount',
              'token_type': 'Bearer',
              'expires_in': 28800,
            }),
            200,
          );
        }

        apiCount++;
        if (apiCount == 1) {
          expect(request.headers['Authorization'], 'Bearer token-1');
          return http.Response(
            jsonEncode({
              'apiVersion': '/addresses/v3',
              'error': {'code': '401', 'message': 'Expired token'},
            }),
            401,
          );
        }

        expect(request.headers['Authorization'], 'Bearer token-2');
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final client = UspsClient(
        UspsClientConfig(clientId: 'cid', clientSecret: 'sec'),
        httpClient: mockHttp,
      );

      final result = await client.transport
          .sendJson('GET', '/addresses/v3/address') as Map<String, dynamic>;

      expect(result, {'ok': true});
      expect(tokenCount, 2);
      expect(apiCount, 2);
    });

    test('retries idempotent GET on 429 honoring Retry-After', () async {
      var apiCount = 0;
      final recordedDelays = <Duration>[];

      final mockHttp = MockClient((request) async {
        if (request.url.path == '/oauth2/v3/token') {
          return http.Response(
            jsonEncode({
              'access_token': 'tok',
              'token_type': 'Bearer',
              'expires_in': 28800,
            }),
            200,
          );
        }

        apiCount++;
        if (apiCount == 1) {
          return http.Response(
            jsonEncode({
              'apiVersion': '/tracking/v3',
              'error': {'code': '429', 'message': 'Rate limit exceeded'},
            }),
            429,
            headers: {'retry-after': '2'},
          );
        }
        return http.Response(jsonEncode({'status': 'delivered'}), 200);
      });

      final client = UspsClient(
        UspsClientConfig(
          clientId: 'cid',
          clientSecret: 'sec',
          retryPolicy: const RetryPolicy(maxRetries: 2),
        ),
        httpClient: mockHttp,
        delay: (d) async => recordedDelays.add(d),
      );

      final result = await client.transport.sendJson(
        'GET',
        '/tracking/v3/tracking/9400',
      ) as Map<String, dynamic>;

      expect(result, {'status': 'delivered'});
      expect(apiCount, 2);
      expect(recordedDelays, [const Duration(seconds: 2)]);
    });

    test('does not retry non-idempotent POST on 503', () async {
      var postCount = 0;
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/oauth2/v3/token') {
          return http.Response(
            jsonEncode({
              'access_token': 'tok',
              'token_type': 'Bearer',
              'expires_in': 28800,
            }),
            200,
          );
        }
        postCount++;
        return http.Response(
          jsonEncode({
            'apiVersion': '/labels/v3',
            'error': {'code': '503', 'message': 'Service unavailable'},
          }),
          503,
        );
      });

      final client = UspsClient(
        UspsClientConfig(
          clientId: 'cid',
          clientSecret: 'sec',
          retryPolicy: const RetryPolicy(maxRetries: 3),
        ),
        httpClient: mockHttp,
        delay: (_) async {},
      );

      await expectLater(
        client.transport.sendJson('POST', '/labels/v3/label', body: {}),
        throwsA(
          isA<UspsApiException>()
              .having((e) => e.statusCode, 'statusCode', 503),
        ),
      );
      expect(postCount, 1);
    });

    test('parses USPS v3 structured error envelope into UspsApiException',
        () async {
      final mockHttp = MockClient((request) async {
        if (request.url.path == '/oauth2/v3/token') {
          return http.Response(
            jsonEncode({
              'access_token': 'tok',
              'token_type': 'Bearer',
              'expires_in': 28800,
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'apiVersion': '/addresses/v3',
            'error': {
              'code': '400',
              'message': 'Invalid address parameters.',
              'errors': [
                {
                  'status': '400',
                  'code': '010001',
                  'title': 'Missing Field',
                  'detail': 'streetAddress is required',
                  'source': {
                    'parameter': 'streetAddress',
                    'example': '123 Main St',
                  },
                },
              ],
            },
          }),
          400,
        );
      });

      final client = UspsClient(
        UspsClientConfig(clientId: 'cid', clientSecret: 'sec'),
        httpClient: mockHttp,
      );

      await expectLater(
        client.transport.sendJson('GET', '/addresses/v3/address'),
        throwsA(
          isA<UspsApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having((e) => e.apiVersion, 'apiVersion', '/addresses/v3')
              .having((e) => e.errorCode, 'errorCode', '400')
              .having((e) => e.errors.length, 'errors.length', 1)
              .having(
                (e) => e.errors.first.sourceParameter,
                'sourceParameter',
                'streetAddress',
              ),
        ),
      );
    });

    test('throws StateError after close() without closing caller client',
        () async {
      var callerClientClosed = false;
      final mockHttp = _TrackingMockClient(() => callerClientClosed = true);

      final client = UspsClient(
        UspsClientConfig(clientId: 'cid', clientSecret: 'sec'),
        httpClient: mockHttp,
      );

      client.close();
      expect(callerClientClosed, isFalse);
      expect(
        () => client.transport.sendJson('GET', '/addresses/v3/address'),
        throwsStateError,
      );
    });
  });
}

final class _TrackingMockClient extends http.BaseClient {
  final void Function() _onClose;

  _TrackingMockClient(this._onClose);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw UnimplementedError();
  }

  @override
  void close() {
    _onClose();
  }
}
