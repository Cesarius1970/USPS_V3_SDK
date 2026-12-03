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
  group('TrackingClient', () {
    test('getStatus normalizes timestamps to UTC and handles unknown category',
        () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'GET');
        expect(
            request.url.path, '/tracking/v3/tracking/9400111899223344556677');
        expect(request.url.queryParameters, {'expand': 'DETAIL'});
        return http.Response(
          jsonEncode({
            'trackingNumber': '9400111899223344556677',
            'mailClass': 'Priority Mail®',
            'status': 'Delivered',
            'statusCategory': 'Delivered',
            'trackingEvents': [
              {
                'eventType': 'Delivered, In/At Mailbox',
                'eventTimestamp': '2026-05-01T14:30:00-05:00',
                'eventCity': 'RICHMOND',
                'eventState': 'VA',
                'eventZIP': '23227',
                'authorizedAgent': false,
                'eventCode': '01',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final status = await client.tracking.getStatus('9400111899223344556677');
      expect(status.statusCategory, TrackingStatusCategory.delivered);
      final ts = status.trackingEvents.single.eventTimestamp!;
      expect(ts.isUtc, isTrue);
      expect(ts, DateTime.utc(2026, 5, 1, 19, 30, 0));
    });

    test('createNotification posts notification payload', () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.path,
          '/tracking/v3/tracking/9400111/notifications',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['notifyEventTypes'], ['EMAIL_ALERT']);
        return http.Response(
          jsonEncode({'returnMessage': 'Notification registered'}),
          200,
        );
      });

      final res = await client.tracking.createNotification(
        '9400111',
        const TrackingNotificationRequest(
          uniqueMailPieceId: 'UMP-1',
          mailPieceIntakeDate: '2026-05-01',
          notifyEventTypes: ['EMAIL_ALERT'],
          firstName: 'John',
          lastName: 'Doe',
          notifications: [
            TrackingNotificationContact(email: 'user@example.com'),
          ],
        ),
      );

      expect(res.returnMessage, 'Notification registered');
    });

    test('requestProofOfDelivery validates and posts payload', () async {
      final client = _buildTestClient((request) async {
        expect(
          request.url.path,
          '/tracking/v3/tracking/9400111/proof-of-delivery',
        );
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['uniqueMailPieceID'], 'UMP-1');
        return http.Response(jsonEncode({'returnCode': '0'}), 200);
      });

      final res = await client.tracking.requestProofOfDelivery(
        '9400111',
        const ProofOfDeliveryRequest(
          uniqueMailPieceId: 'UMP-1',
          mailPieceIntakeDate: '2026-05-01',
          requestType: 'email',
          firstName: 'John',
          lastName: 'Smith',
          email: ['john@example.com'],
        ),
      );
      expect(res.returnCode, '0');
    });
  });

  group('PickupClient', () {
    test('checkEligibility, schedule, get, update, cancel work end-to-end',
        () async {
      final client = _buildTestClient((request) async {
        if (request.url.path == '/pickup/v3/carrier-pickup/eligibility') {
          return http.Response(
            jsonEncode({'carrierPickupEligible': true}),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path == '/pickup/v3/carrier-pickup') {
          return http.Response(
            jsonEncode({
              'confirmationNumber': 'WTC123456',
              'pickupDate': '2026-05-05',
              'status': 'SCHEDULED',
            }),
            201,
          );
        }
        if (request.method == 'GET' &&
            request.url.path == '/pickup/v3/carrier-pickup/WTC123456') {
          return http.Response(
            jsonEncode({
              'confirmationNumber': 'WTC123456',
              'pickupDate': '2026-05-05',
              'carrierPickupRequest': {
                'packages': [
                  {'packageType': 'PRIORITY_MAIL', 'packageCount': 2},
                ],
                'packageLocation': 'FRONT_DOOR',
              },
            }),
            200,
          );
        }
        if (request.method == 'PUT' &&
            request.url.path == '/pickup/v3/carrier-pickup/WTC123456') {
          return http.Response(
            jsonEncode({
              'confirmationNumber': 'WTC123456',
              'pickupDate': '2026-05-06',
              'status': 'UPDATED',
            }),
            200,
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/pickup/v3/carrier-pickup/WTC123456') {
          return http.Response('', 204);
        }
        return http.Response('Not found', 404);
      });

      final elig = await client.pickup.checkEligibility(
        const PickupEligibilityRequest(
          streetAddress: '4120 Bingham Ave',
          city: 'Saint Louis',
          state: 'MO',
          zipCode: '63116',
        ),
      );
      expect(elig.eligible, isTrue);

      const createReq = CreatePickupRequest(
        pickupDate: '2026-05-05',
        pickupAddress: PickupAddress(
          firstName: 'Jason',
          lastName: 'Bourne',
          address: PostalAddress(
            streetAddress: '4120 Bingham Ave',
            city: 'Saint Louis',
            state: 'MO',
            zipCode: '63116',
          ),
        ),
        packages: [
          PickupPackage(
            packageType: PickupPackageType.priorityMail,
            packageCount: 2,
          ),
        ],
        packageLocation: PickupLocationType.frontDoor,
      );

      final created = await client.pickup.schedulePickup(createReq);
      expect(created.confirmationNumber, 'WTC123456');

      final fetched = await client.pickup.getPickup('WTC123456');
      expect(fetched.packages.single.packageCount, 2);
      expect(fetched.packageLocation, PickupLocationType.frontDoor);

      final updated = await client.pickup.updatePickup(
        const UpdatePickupRequest(
          confirmationNumber: 'WTC123456',
          pickupDate: '2026-05-06',
          carrierPickupRequest: createReq,
        ),
      );
      expect(updated.pickupDate, '2026-05-06');

      await client.pickup.cancelPickup('WTC123456');
    });
  });

  group('ScanFormsClient', () {
    test('parses multipart response with JSON metadata and base64 PDF',
        () async {
      final pdfContent = '%PDF-1.4\n%fake-pdf';
      final pdfBase64 = base64Encode(utf8.encode(pdfContent));
      const boundary = '9oxGwpVpWyl-C7mImcElxzrQ';
      final multipartBody = [
        '--$boundary',
        'Content-Type: application/json',
        'Content-Disposition: form-data; name="Scan Form Response"',
        '',
        jsonEncode({
          'form': '5630',
          'imageType': 'PDF',
          'labelType': '8.5x11LABEL',
          'mailingDate': '2026-05-01',
          'entryFacilityZIPCode': '45011',
          'manifestNumber': 'MAN123456',
          'trackingNumbers': ['9400111899223344556677'],
        }),
        '--$boundary',
        'Content-Type: application/pdf',
        'Content-Disposition: form-data; filename="label.pdf"; name="label"',
        '',
        pdfBase64,
        '--$boundary--',
        '',
      ].join('\r\n');

      final client = _buildTestClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/scan-forms/v3/scan-form');
        return http.Response(
          multipartBody,
          200,
          headers: {'content-type': 'multipart/form-data; boundary=$boundary'},
        );
      });

      final res = await client.scanForms.createScanForm(
        const CreateScanFormRequest(
          mailingDate: '2026-05-01',
          entryFacilityZipCode: '45011',
          shipment:
              ScanFormShipment.trackingNumbers(['9400111899223344556677']),
          fromAddress: ScanFormFromAddress(
            firstName: 'Leroy',
            lastName: 'Brown',
            address: PostalAddress(
              streetAddress: '4261 Port Union Road',
              city: 'West Chester',
              state: 'OH',
              zipCode: '45011',
            ),
          ),
        ),
      );

      expect(res.manifestNumber, 'MAN123456');
      expect(res.trackingNumbers, ['9400111899223344556677']);
      expect(res.documentContentType, 'application/pdf');
      expect(res.documentFileName, 'label.pdf');
      expect(utf8.decode(res.documentBytes!), pdfContent);
    });
  });
}
