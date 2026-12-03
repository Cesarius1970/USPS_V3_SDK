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
  group('ServiceStandardsClient', () {
    test('getEstimates requires acceptanceDate and parses delivery date',
        () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/service-standards/v3/estimates');
        expect(request.url.queryParameters, {
          'originZIPCode': '10018',
          'destinationZIPCode': '95823',
          'acceptanceDate': '2026-05-01',
          'mailClass': 'PRIORITY_MAIL',
        });
        return http.Response(
          jsonEncode([
            {
              'mailClass': 'PRIORITY_MAIL',
              'serviceStandard': 2,
              'serviceStandardMessage': '2-Day',
              'delivery': {'scheduledDeliveryDate': '2026-05-03'},
              'acceptanceLocations': {
                'facilityType': 'POST OFFICE',
                'streetAddress': '223 W 38TH ST',
                'city': 'NEW YORK',
                'state': 'NY',
                'ZIPCode': '10018',
              },
            },
          ]),
          200,
        );
      });

      await expectLater(
        client.serviceStandards.getEstimates(
          const ServiceStandardsRequest(
            originZipCode: '10018',
            destinationZipCode: '95823',
          ),
        ),
        throwsA(isA<UspsValidationException>()),
      );

      final res = await client.serviceStandards.getEstimates(
        const ServiceStandardsRequest(
          originZipCode: '10018',
          destinationZipCode: '95823',
          acceptanceDate: '2026-05-01',
          mailClass: MailClass.priorityMail,
        ),
      );
      expect(res, hasLength(1));
      expect(res.single.serviceStandard, 2);
      expect(res.single.delivery?.scheduledDeliveryDate, '2026-05-03');
      expect(res.single.acceptanceLocations?.address.city, 'NEW YORK');
    });

    test('getStandards and getInternationalStandard parse responses', () async {
      final client = _buildTestClient((request) async {
        if (request.url.path == '/service-standards/v3/standards') {
          return http.Response(
            jsonEncode([
              {'mailClass': 'USPS_GROUND_ADVANTAGE', 'serviceStandard': 4},
            ]),
            200,
          );
        }
        if (request.url.path ==
            '/international-service-standard/v3/international-service-standard') {
          expect(request.url.queryParameters, {
            'countryCode': 'CA',
            'mailClass': 'FIRST-CLASS_PACKAGE_INTERNATIONAL_SERVICE',
          });
          return http.Response(
            jsonEncode({
              'countryCode': 'CA',
              'mailClass': 'FIRST-CLASS_PACKAGE_INTERNATIONAL_SERVICE',
              'serviceStandardMessage': '6-10 Business Days',
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final domestic = await client.serviceStandards.getStandards(
        const ServiceStandardsRequest(
          originZipCode: '10018',
          destinationZipCode: '95823',
        ),
      );
      expect(domestic.single.mailClass, MailClass.uspsGroundAdvantage);

      final intl = await client.serviceStandards.getInternationalStandard(
        const InternationalServiceStandardRequest(
          countryCode: 'CA',
          mailClass: MailClass.firstClassPackageInternationalService,
        ),
      );
      expect(intl.serviceStandardMessage, '6-10 Business Days');
    });
  });

  group('ShippingOptionsClient', () {
    test('searchOptions posts request and parses nested hierarchy', () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/shipments/v3/options/search');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['shippingFilter'], 'PRICE');
        return http.Response(
          jsonEncode({
            'originZIPCode': '05485-8016',
            'destinationZIPCode': '38746-0230',
            'pricingOptions': [
              {
                'priceType': 'COMMERCIAL',
                'shippingOptions': [
                  {
                    'mailClass': 'PARCEL_SELECT',
                    'rateOptions': [
                      {
                        'commitment': {
                          'name': '3 Days',
                          'scheduleDeliveryDate': '2026-05-04',
                        },
                        'totalPrice': 3.40,
                        'totalBasePrice': 3.40,
                        'rates': [
                          {
                            'description': 'Parcel Select DDU',
                            'SKU': 'PS-1',
                            'price': 3.40,
                          },
                        ],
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

      final res = await client.shippingOptions.searchOptions(
        const ShippingOptionsRequest(
          pricingOptions: [
            ShippingPricingOption(
              priceType: PriceType.commercial,
              paymentAccount: ShippingPaymentAccount(
                accountType: AccountType.eps,
                accountNumber: '123456',
              ),
            ),
          ],
          originZipCode: '05485-8016',
          destinationZipCode: '38746 0230',
          destinationEntryFacilityType: DestinationEntryFacilityType.none,
          packageDescription: ShippingPackageDescription(
            weight: 1,
            length: 1,
            height: 1,
            width: 1,
            mailClass: MailClass.priorityMail,
            extraServices: [920],
            mailingDate: '2026-05-01',
            packageValue: 35,
          ),
          shippingFilter: 'PRICE',
        ),
      );

      final tier = res.pricingOptions.single;
      expect(tier.priceType, PriceType.commercial);
      final mailOpt = tier.shippingOptions.single;
      expect(mailOpt.mailClass, MailClass.parcelSelect);
      final rateOpt = mailOpt.rateOptions.single;
      expect(rateOpt.commitment?.name, '3 Days');
      expect(rateOpt.totalPrice, 3.40);
      expect(rateOpt.rates.single.sku, 'PS-1');
    });
  });
}
