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
  group('PaymentsClient', () {
    test('createPaymentAuthorization returns token and redacts toString',
        () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/payments/v3/payment-authorization');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['roles'], hasLength(2));
        return http.Response(
          jsonEncode({
            'paymentAuthorizationToken': 'pay-secret-jwt-token',
            'roles': body['roles'],
          }),
          200,
        );
      });

      final token = await client.payments.createPaymentAuthorization(
        const PaymentAuthorizationRequest(
          roles: [
            PaymentRole(
              roleName: PaymentRoleName.payer,
              crid: '111',
              mid: '222',
              accountType: AccountType.eps,
              accountNumber: '999',
            ),
            PaymentRole(
              roleName: PaymentRoleName.labelOwner,
              crid: '111',
              mid: '222',
              accountType: AccountType.eps,
              accountNumber: '999',
            ),
          ],
        ),
      );

      expect(token.paymentAuthorizationToken, 'pay-secret-jwt-token');
      expect(token.toString(), isNot(contains('pay-secret-jwt-token')));
    });

    test('inquireAccount sends query params and parses balance', () async {
      final client = _buildTestClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/payments/v3/payment-account/999');
        expect(request.url.queryParameters, {
          'accountType': 'EPS',
          'amount': '100.0',
        });
        return http.Response(
          jsonEncode({
            'accountNumber': '999',
            'accountType': 'EPS',
            'availableBalance': 500.25,
            'sufficientFunds': true,
          }),
          200,
        );
      });

      final res = await client.payments.inquireAccount(
        const PaymentAccountInquiryRequest(accountNumber: '999', amount: 100.0),
      );
      expect(res.availableBalance, 500.25);
      expect(res.sufficientFunds, isTrue);
    });
  });

  group('DomesticLabelsClient', () {
    const labelReq = DomesticLabelRequest(
      imageInfo: LabelImageInfo(
        imageType: LabelImageType.pdf,
        labelType: LabelType.label4x6,
      ),
      toAddress: LabelAddress(
        firstName: 'Joe',
        lastName: 'Doe',
        streetAddress: '1100 Wyoming',
        city: 'St. Louis',
        state: 'MO',
        zipCode: '63118',
      ),
      fromAddress: LabelAddress(
        firstName: 'John',
        lastName: 'Smith',
        streetAddress: '4120 Bingham',
        city: 'St. Louis',
        state: 'MO',
        zipCode: '63116',
      ),
      packageDescription: PackageDescription(
        mailClass: MailClass.uspsGroundAdvantage,
        weight: 0.5,
        length: 9,
        width: 6,
        height: 2,
        mailingDate: '2026-05-01',
      ),
    );

    test(
        'createLabel sends X-Payment-Authorization-Token and decodes multipart PDF + receipt',
        () async {
      final labelPdf = '%PDF-1.4\nlabel-bytes';
      final receiptPdf = '%PDF-1.4\nreceipt-bytes';
      const boundary = 'usps-label-boundary';
      final body = [
        '--$boundary',
        'Content-Type: application/json',
        'Content-Disposition: form-data; name="labelMetadata"',
        '',
        jsonEncode({
          'labelMetadata': {
            'trackingNumber': '9400111899223344556677',
            'postage': 5.45,
            'zone': '02',
          },
        }),
        '--$boundary',
        'Content-Type: application/pdf',
        'Content-Disposition: form-data; name="labelImage"; filename="label.pdf"',
        '',
        base64Encode(utf8.encode(labelPdf)),
        '--$boundary',
        'Content-Type: application/pdf',
        'Content-Disposition: form-data; name="receiptImage"; filename="receipt.pdf"',
        '',
        base64Encode(utf8.encode(receiptPdf)),
        '--$boundary--',
        '',
      ].join('\r\n');

      final client = _buildTestClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/labels/v3/label');
        expect(request.headers['X-Payment-Authorization-Token'], 'pay-tok-1');
        return http.Response(
          body,
          200,
          headers: {'content-type': 'multipart/form-data; boundary=$boundary'},
        );
      });

      final res = await client.labels.createLabel(
        labelReq,
        paymentAuthorizationToken: 'pay-tok-1',
      );
      expect(res.trackingNumber, '9400111899223344556677');
      expect(res.postage, 5.45);
      expect(res.zone, '02');
      expect(utf8.decode(res.labelImageBytes!), labelPdf);
      expect(utf8.decode(res.receiptImageBytes!), receiptPdf);
    });

    test('editLabel, reprintLabel, and cancelLabel call expected endpoints',
        () async {
      final client = _buildTestClient((request) async {
        if (request.method == 'PATCH' &&
            request.url.path == '/labels/v3/label/9400111') {
          expect(request.headers['X-Payment-Authorization-Token'], 'pay-tok-1');
          final ops = jsonDecode(request.body) as List<dynamic>;
          expect(ops.single['op'], 'replace');
          return http.Response(
            jsonEncode({'trackingNumber': '9400111', 'postage': 6.10}),
            200,
          );
        }
        if (request.method == 'POST' &&
            request.url.path == '/labels/v3/label-reprint/9400111') {
          return http.Response(
            jsonEncode({
              'trackingNumber': '9400111',
              'labelImage': base64Encode(utf8.encode('ZPL-DATA')),
            }),
            200,
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path == '/labels/v3/label/9400111') {
          return http.Response(
            jsonEncode({'trackingNumber': '9400111', 'status': 'CANCELLED'}),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final edited = await client.labels.editLabel(
        '9400111',
        const [
          JsonPatchOperation(
            op: 'replace',
            path: '/packageDescription/weight',
            value: 1.0,
          ),
        ],
        paymentAuthorizationToken: 'pay-tok-1',
      );
      expect(edited.postage, 6.10);

      final reprinted = await client.labels.reprintLabel('9400111');
      expect(utf8.decode(reprinted.labelImageBytes!), 'ZPL-DATA');

      final cancelled = await client.labels.cancelLabel('9400111');
      expect(cancelled.status, 'CANCELLED');
    });
  });

  group('InternationalLabelsClient', () {
    test('createLabel decodes JSON base64 labelImage and cancelLabel works',
        () async {
      final client = _buildTestClient((request) async {
        if (request.method == 'POST' &&
            request.url.path ==
                '/international-labels/v3/international-label') {
          expect(request.headers['X-Payment-Authorization-Token'], 'pay-tok-2');
          return http.Response(
            jsonEncode({
              'trackingNumber': 'EC123456789US',
              'postage': 48.90,
              'labelImage': base64Encode(utf8.encode('INTL-PDF')),
            }),
            200,
          );
        }
        if (request.method == 'DELETE' &&
            request.url.path ==
                '/international-labels/v3/international-label/EC123456789US') {
          return http.Response(
            jsonEncode({
              'trackingNumber': 'EC123456789US',
              'status': 'REFUND_REQUESTED',
            }),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final created = await client.internationalLabels.createLabel(
        const InternationalLabelRequest(
          toAddress: LabelAddress(
            firstName: 'Charlie',
            lastName: 'Collins',
            streetAddress: '118 Avenue De France',
            city: 'Paris',
            postalCode: '75013',
            country: 'France',
            countryIsoAlpha2Code: 'FR',
          ),
          fromAddress: LabelAddress(
            firstName: 'Bob',
            lastName: 'Smith',
            streetAddress: '4120 Bingham',
            city: 'St. Louis',
            state: 'MO',
            zipCode: '63116',
          ),
          packageDescription: PackageDescription(
            mailClass: MailClass.priorityMailInternational,
            weight: 2.0,
            length: 10,
            width: 8,
            height: 4,
            mailingDate: '2026-05-01',
          ),
          customsForm: CustomsForm(
            contentType: 'MERCHANDISE',
            contents: [
              CustomsContentItem(
                itemDescription: 'T-Shirt',
                quantity: 1,
                itemWeight: 1.0,
                itemValue: 25.0,
                countryOfOrigin: 'US',
              ),
            ],
          ),
        ),
        paymentAuthorizationToken: 'pay-tok-2',
      );

      expect(created.trackingNumber, 'EC123456789US');
      expect(utf8.decode(created.labelImageBytes!), 'INTL-PDF');

      final cancelled = await client.internationalLabels.cancelLabel(
        'EC123456789US',
      );
      expect(cancelled.status, 'REFUND_REQUESTED');
    });
  });
}
