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
  group('PricesClient (Domestic)', () {
    test('searchTotalRates posts JSON body and parses rateOptions', () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/prices/v3/total-rates/search');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['originZIPCode'], '36105');
        expect(body['mailClass'], 'PARCEL_SELECT');
        expect(body['extraServices'], [415]);

        return http.Response(
          jsonEncode({
            'rateOptions': [
              {
                'totalBasePrice': 8.65,
                'totalPrice': 12.65,
                'rates': [
                  {
                    'SKU': 'DUXP0XXXUC01080',
                    'description': 'USPS Ground Advantage Nonstandard',
                    'mailClass': 'USPS_GROUND_ADVANTAGE',
                    'priceType': 'COMMERCIAL',
                    'price': 8.65,
                    'weight': 2.5,
                    'zone': '05',
                    'fees': [
                      {
                        'name': 'Nonstandard Length > 22',
                        'SKU': 'D811XUXXXXX0000',
                        'price': 4.0,
                      },
                    ],
                  },
                ],
              },
            ],
          }),
          200,
        );
      });

      final res = await client.prices.searchTotalRates(
        const DomesticTotalRatesRequest(
          originZipCode: '36105',
          destinationZipCode: '78207',
          weight: 7,
          length: 9,
          width: 0.25,
          height: 6,
          mailClass: MailClass.parcelSelect,
          priceType: PriceType.commercial,
          extraServices: [415],
        ),
      );

      expect(res.rateOptions, hasLength(1));
      expect(res.rateOptions.first.totalPrice, 12.65);
      final rate = res.rateOptions.first.rates.first;
      expect(rate.mailClass, MailClass.uspsGroundAdvantage);
      expect(rate.fees.single.price, 4.0);
    });

    test('searchBaseRates rejects non-positive weight before HTTP', () async {
      final client = _buildTestClient(
        (_) async => throw StateError('Should not call HTTP'),
      );

      await expectLater(
        client.prices.searchBaseRates(
          const DomesticBaseRatesRequest(
            originZipCode: '78664',
            destinationZipCode: '78665',
            weight: 0,
            length: 9,
            width: 0.25,
            height: 6,
            mailClass: MailClass.parcelSelect,
          ),
        ),
        throwsA(isA<UspsValidationException>()),
      );
    });

    test('searchLetterRates serializes nonMachinableIndicators', () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/prices/v3/letter-rates/search');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['nonMachinableIndicators'], {'isRigid': true});
        return http.Response(
          jsonEncode({
            'totalBasePrice': 1.12,
            'rates': [
              {'SKU': 'L1', 'price': 1.12, 'mailClass': 'FUTURE_NEW_CLASS'},
            ],
          }),
          200,
        );
      });

      final res = await client.prices.searchLetterRates(
        const DomesticLetterRatesRequest(
          weight: 3.5,
          length: 4.0,
          height: 5.0,
          thickness: 0.25,
          nonMachinableIndicators: NonMachinableIndicators(isRigid: true),
        ),
      );

      expect(res.totalBasePrice, 1.12);
      expect(res.rates.single.mailClass, MailClass.unknown);
      expect(res.rates.single.rawMailClass, 'FUTURE_NEW_CLASS');
    });
  });

  group('InternationalPricesClient', () {
    test(
        'searchTotalRates posts to /international-prices/v3/total-rates/search',
        () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/international-prices/v3/total-rates/search');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['destinationCountryCode'], 'CA');
        return http.Response(
          jsonEncode({
            'rateOptions': [
              {
                'totalBasePrice': 55.20,
                'totalPrice': 55.20,
                'rates': [
                  {
                    'SKU': 'INTL-1',
                    'mailClass': 'PRIORITY_MAIL_EXPRESS_INTERNATIONAL',
                    'priceType': 'COMMERCIAL',
                    'price': 55.20,
                  },
                ],
              },
            ],
          }),
          200,
        );
      });

      final res = await client.internationalPrices.searchTotalRates(
        const InternationalTotalRatesRequest(
          originZipCode: '22407',
          destinationCountryCode: 'CA',
          weight: 1.2,
          length: 6,
          width: 6,
          height: 6,
          mailClass: MailClass.priorityMailExpressInternational,
          priceType: PriceType.commercial,
        ),
      );

      expect(res.rateOptions.single.totalPrice, 55.20);
      expect(
        res.rateOptions.single.rates.single.mailClass,
        MailClass.priorityMailExpressInternational,
      );
    });
  });
}
