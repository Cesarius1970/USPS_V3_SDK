import '../core/json_helpers.dart';
import '../core/usps_http_transport.dart';
import 'locations_models.dart';

/// Client for the USPS Locations v3 REST API (`/locations/v3`).
final class LocationsClient {
  final UspsHttpTransport _transport;

  /// Creates a [LocationsClient].
  const LocationsClient(this._transport);

  /// Searches for nearby USPS Post Office retail locations.
  ///
  /// Calls `GET /locations/v3/post-office-locations`.
  Future<List<PostOfficeLocation>> findPostOffices(
    PostOfficeLocationsRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/locations/v3/post-office-locations',
      queryParameters: request.toQueryParameters(),
    );
    final rawLocations =
        json is List ? json : asJsonList(asJsonMap(json)?['locations']);
    return rawLocations
        .map(asJsonMap)
        .whereType<Map<String, dynamic>>()
        .map(PostOfficeLocation.fromJson)
        .toList(growable: false);
  }

  /// Searches for eligible destination entry drop-off locations.
  ///
  /// Calls `GET /locations/v3/dropoff-locations`.
  Future<List<DropoffLocation>> findDropoffLocations(
    DropoffLocationsRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/locations/v3/dropoff-locations',
      queryParameters: request.toQueryParameters(),
    );
    final rawLocations =
        json is List ? json : asJsonList(asJsonMap(json)?['locations']);
    return rawLocations
        .map(asJsonMap)
        .whereType<Map<String, dynamic>>()
        .map(DropoffLocation.fromJson)
        .toList(growable: false);
  }

  /// Searches for USPS parcel locker locations.
  ///
  /// Calls `GET /locations/v3/parcel-locker-locations`.
  Future<List<ParcelLockerLocation>> findParcelLockers([
    ParcelLockerLocationsRequest request = const ParcelLockerLocationsRequest(),
  ]) async {
    final json = await _transport.sendJson(
      'GET',
      '/locations/v3/parcel-locker-locations',
      queryParameters: request.toQueryParameters(),
    );
    final rawLocations =
        json is List ? json : asJsonList(asJsonMap(json)?['locations']);
    return rawLocations
        .map(asJsonMap)
        .whereType<Map<String, dynamic>>()
        .map(ParcelLockerLocation.fromJson)
        .toList(growable: false);
  }
}
