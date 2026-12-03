import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:usps_v3_sdk/usps_v3_sdk.dart';

UspsClient _buildTestClient(MockClientHandler handler) {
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
    return handler(request);
  });
  return UspsClient(
    UspsClientConfig(clientId: 'cid', clientSecret: 'sec'),
    httpClient: mockHttp,
  );
}

void main() {
  group('AddressesClient', () {
    test('validateAddress sends expected query params and parses DPV',
        () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/addresses/v3/address');
        expect(request.url.queryParameters, {
          'streetAddress': '3120 M St',
          'secondaryAddress': 'NW',
          'city': 'Washington',
          'state': 'DC',
        });
        return http.Response(
          jsonEncode({
            'firm': 'ACME CORP',
            'address': {
              'streetAddress': '3120 M ST NW',
              'city': 'WASHINGTON',
              'state': 'DC',
              'ZIPCode': '20007',
              'ZIPPlus4': '3704',
            },
            'additionalInfo': {
              'deliveryPoint': '20',
              'carrierRoute': 'C001',
              'DPVConfirmation': 'Y',
              'DPVCMRA': 'N',
              'business': 'Y',
              'vacant': 'N',
            },
            'corrections': [
              {'code': '32', 'text': 'Default match'},
            ],
            'matches': [
              {'code': '31', 'text': 'Single Response - exact match'},
            ],
          }),
          200,
        );
      });

      final res = await client.addresses.validateAddress(
        const AddressValidationRequest(
          streetAddress: '3120 M St',
          secondaryAddress: 'NW',
          city: 'Washington',
          state: 'DC',
        ),
      );

      expect(res.firm, 'ACME CORP');
      expect(res.address.zipCode, '20007');
      expect(res.address.zipPlus4, '3704');
      expect(res.additionalInfo?.dpvConfirmation, DpvConfirmation.confirmed);
      expect(res.additionalInfo?.business, isTrue);
      expect(res.additionalInfo?.vacant, isFalse);
      expect(res.corrections.first.code, '32');
      expect(res.matches.first.code, '31');
    });

    test('validateAddress rejects missing city/state and zipCode', () async {
      final client = _buildTestClient(
        (_) async => throw StateError('Should not call HTTP'),
      );

      await expectLater(
        client.addresses.validateAddress(
          const AddressValidationRequest(streetAddress: '123 Main St'),
        ),
        throwsA(isA<UspsValidationException>()),
      );
    });

    test('getCityAndState validates 5-digit ZIP and parses response', () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/addresses/v3/city-state');
        expect(request.url.queryParameters, {'ZIPCode': '10018'});
        return http.Response(
          jsonEncode({'city': 'NEW YORK', 'state': 'NY', 'ZIPCode': '10018'}),
          200,
        );
      });

      await expectLater(
        client.addresses.getCityAndState('1234'),
        throwsA(isA<UspsValidationException>()),
      );

      final res = await client.addresses.getCityAndState('10018');
      expect(res.city, 'NEW YORK');
      expect(res.state, 'NY');
      expect(res.zipCode, '10018');
    });

    test('lookupZipCode sends query params and parses ZIP+4', () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/addresses/v3/zipcode');
        expect(request.url.queryParameters['city'], 'Saint Louis');
        return http.Response(
          jsonEncode({
            'address': {
              'streetAddress': '520 MARYVILLE CENTRE DR',
              'city': 'SAINT LOUIS',
              'state': 'MO',
              'ZIPCode': '63141',
              'ZIPPlus4': '5811',
            },
          }),
          200,
        );
      });

      final res = await client.addresses.lookupZipCode(
        const ZipCodeLookupRequest(
          streetAddress: '520 Maryville Centre Drive',
          city: 'Saint Louis',
          state: 'MO',
        ),
      );

      expect(res.address.zipCode, '63141');
      expect(res.address.zipPlus4, '5811');
    });
  });
}
