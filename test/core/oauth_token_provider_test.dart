import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:usps_v3_sdk/usps_v3_sdk.dart';

void main() {
  group('OAuthTokenProvider', () {
    test('fetches, caches, and proactively refreshes near expiry', () async {
      var now = DateTime.utc(2026, 1, 1, 12, 0, 0);
      var tokenCalls = 0;

      final mockHttp = MockClient((request) async {
        tokenCalls++;
        expect(request.method, 'POST');
        expect(request.url.path, '/oauth2/v3/token');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['grant_type'], 'client_credentials');
        expect(body['client_id'], 'cid-123');
        expect(body['client_secret'], 'sec-456');

        return http.Response(
          jsonEncode({
            'access_token': 'tok-$tokenCalls',
            'token_type': 'Bearer',
            'expires_in': 3600,
          }),
          200,
        );
      });

      final client = UspsClient(
        UspsClientConfig(
          clientId: 'cid-123',
          clientSecret: 'sec-456',
          environment: UspsEnvironment.sandbox,
          tokenRefreshBuffer: const Duration(minutes: 5),
        ),
        httpClient: mockHttp,
        clock: () => now,
      );

      final t1 = await client.tokenProvider.getValidToken();
      final t2 = await client.tokenProvider.getValidToken();
      expect(t1.accessToken, 'tok-1');
      expect(t2.accessToken, 'tok-1');
      expect(tokenCalls, 1);
      expect(t1.toString(), isNot(contains('tok-1')));

      // Advance into the 5-minute refresh buffer before expiry.
      now = now.add(const Duration(minutes: 56));
      final t3 = await client.tokenProvider.getValidToken();
      expect(t3.accessToken, 'tok-2');
      expect(tokenCalls, 2);
    });

    test('deduplicates concurrent token refresh requests', () async {
      var tokenCalls = 0;
      final mockHttp = MockClient((request) async {
        tokenCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return http.Response(
          jsonEncode({
            'access_token': 'shared-token',
            'token_type': 'Bearer',
            'expires_in': 28800,
          }),
          200,
        );
      });

      final client = UspsClient(
        UspsClientConfig(clientId: 'cid', clientSecret: 'sec'),
        httpClient: mockHttp,
      );

      final results = await Future.wait([
        client.tokenProvider.getValidToken(),
        client.tokenProvider.getValidToken(),
        client.tokenProvider.getValidToken(),
      ]);

      expect(tokenCalls, 1);
      expect(results.map((t) => t.accessToken), everyElement('shared-token'));
    });

    test('throws UspsAuthException on invalid_client response', () async {
      final mockHttp = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': 'invalid_client',
            'error_description': 'Client authentication failed.',
          }),
          401,
        );
      });

      final client = UspsClient(
        UspsClientConfig(clientId: 'bad', clientSecret: 'bad-secret'),
        httpClient: mockHttp,
      );

      await expectLater(
        client.tokenProvider.getValidToken(),
        throwsA(
          isA<UspsAuthException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.errorCode, 'errorCode', 'invalid_client')
              .having(
                (e) => e.message,
                'message',
                'Client authentication failed.',
              ),
        ),
      );
    });
  });
}
