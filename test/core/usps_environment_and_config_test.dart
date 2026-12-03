import 'package:test/test.dart';
import 'package:usps_v3_sdk/usps_v3_sdk.dart';

void main() {
  group('UspsEnvironment', () {
    test('uses official USPS production and sandbox base URIs', () {
      expect(
        UspsEnvironment.production.baseUri.toString(),
        'https://apis.usps.com',
      );
      expect(
        UspsEnvironment.sandbox.baseUri.toString(),
        'https://apis-tem.usps.com',
      );
    });

    test('resolves paths and query parameters cleanly', () {
      final uri = UspsEnvironment.sandbox.resolve('/addresses/v3/address', {
        'streetAddress': '123 Main St',
        'ZIPCode': '12345',
      });
      expect(uri.scheme, 'https');
      expect(uri.host, 'apis-tem.usps.com');
      expect(uri.path, '/addresses/v3/address');
      expect(uri.queryParameters, {
        'streetAddress': '123 Main St',
        'ZIPCode': '12345',
      });
    });

    test('rejects invalid custom base URIs', () {
      expect(
        () => UspsEnvironment.custom(Uri.parse('ftp://example.com')),
        throwsArgumentError,
      );
      expect(
        () => UspsEnvironment.custom(Uri.parse('/relative/path')),
        throwsArgumentError,
      );
    });
  });

  group('UspsClientConfig', () {
    test('rejects empty clientId or clientSecret', () {
      expect(
        () => UspsClientConfig(clientId: '  ', clientSecret: 'secret'),
        throwsArgumentError,
      );
      expect(
        () => UspsClientConfig(clientId: 'client', clientSecret: ''),
        throwsArgumentError,
      );
    });

    test('redacts credentials in toString', () {
      final config = UspsClientConfig(
        clientId: 'my-super-client-id',
        clientSecret: 'super-secret-value-12345',
      );
      final text = config.toString();
      expect(text, isNot(contains('super-secret-value-12345')));
      expect(text, isNot(contains('my-super-client-id')));
      expect(text, contains('***'));
    });
  });
}
