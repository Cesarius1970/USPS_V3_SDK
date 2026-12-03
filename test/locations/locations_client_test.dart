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
  group('LocationsClient', () {
    test('findPostOffices parses locations wrapper', () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/locations/v3/post-office-locations');
        expect(
            request.url.queryParameters, {'ZIPCode': '10463', 'radius': '1'});
        return http.Response(
          jsonEncode({
            'locations': [
              {
                'facilityId': '1369089',
                'facilityName': 'KINGSBRIDGE',
                'postOfficeType': 'POST_OFFICE',
                'distance': 0.2,
                'facilityAddress': {
                  'streetAddress': '5517 BROADWAY',
                  'city': 'BRONX',
                  'state': 'NY',
                  'ZIPCode': '10463',
                },
                'geoCoordinates': {
                  'latitude': 40.877367,
                  'longitude': -73.9063
                },
                'passports': {'appointmentRequired': false, 'photoCost': 15},
              },
            ],
          }),
          200,
        );
      });

      final locations = await client.locations.findPostOffices(
        const PostOfficeLocationsRequest(zipCode: '10463', radius: 1),
      );

      expect(locations, hasLength(1));
      expect(locations.first.facilityName, 'KINGSBRIDGE');
      expect(locations.first.geoCoordinates?.latitude, closeTo(40.877, 0.001));
      expect(locations.first.passports?.photoCost, 15);
    });

    test('findDropoffLocations parses top-level JSON array', () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/locations/v3/dropoff-locations');
        expect(request.url.queryParameters, {
          'mailClass': 'PARCEL_SELECT',
          'destinationZIPCode': '30343',
        });
        return http.Response(
          jsonEncode([
            {
              'dropShipmentKey': 'K020303',
              'facilityName': 'ATLANTA GA RPDC',
              'destinationZIPCode': '303',
              'destinationEntryFacilityType':
                  'DESTINATION_NETWORK_DISTRIBUTION_CENTER',
              'acceptedPackageTypes': [
                {
                  'mailClass': 'BOUND_PRINTED_MATTER',
                  'processingCategory': 'FLATS',
                  'palletized': 'BOTH',
                },
              ],
            },
          ]),
          200,
        );
      });

      final locations = await client.locations.findDropoffLocations(
        const DropoffLocationsRequest(
          mailClass: 'PARCEL_SELECT',
          destinationZipCode: '30343',
        ),
      );

      expect(locations, hasLength(1));
      expect(locations.first.dropShipmentKey, 'K020303');
      expect(locations.first.acceptedPackageTypes.first.palletized, 'BOTH');
    });

    test('findParcelLockers sends optional query params', () async {
      final client = _buildTestClient((request) async {
        expect(request.url.path, '/locations/v3/parcel-locker-locations');
        expect(request.url.queryParameters, {'ZIPCode': '10001'});
        return http.Response(
          jsonEncode({
            'locations': [
              {'facilityId': 'PL-1', 'facilityName': 'MIDTOWN LOCKER'},
            ],
          }),
          200,
        );
      });

      final lockers = await client.locations.findParcelLockers(
        const ParcelLockerLocationsRequest(zipCode: '10001'),
      );
      expect(lockers.single.facilityId, 'PL-1');
    });
  });
}
