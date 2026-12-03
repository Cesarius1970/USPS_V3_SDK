import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../core/usps_http_transport.dart';
import 'address_models.dart';

/// Client for the USPS Addresses v3 REST API (`/addresses/v3`).
final class AddressesClient {
  final UspsHttpTransport _transport;

  /// Creates an [AddressesClient].
  const AddressesClient(this._transport);

  /// Standardizes and validates a domestic street address.
  ///
  /// Calls `GET /addresses/v3/address`.
  Future<AddressValidationResponse> validateAddress(
    AddressValidationRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/addresses/v3/address',
      queryParameters: request.toQueryParameters(),
    );
    return AddressValidationResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Looks up the city and state for a 5-digit [zipCode].
  ///
  /// Calls `GET /addresses/v3/city-state`.
  Future<CityStateResponse> getCityAndState(String zipCode) async {
    final normalized = zipCode.trim();
    if (!RegExp(r'^\d{5}$').hasMatch(normalized)) {
      throw const UspsValidationException(
        'zipCode must be a 5-digit US ZIP code.',
        field: 'zipCode',
      );
    }
    final json = await _transport.sendJson(
      'GET',
      '/addresses/v3/city-state',
      queryParameters: <String, dynamic>{'ZIPCode': normalized},
    );
    return CityStateResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Looks up the 5-digit ZIP Code and ZIP+4 for a street address, city, and
  /// state.
  ///
  /// Calls `GET /addresses/v3/zipcode`.
  Future<ZipCodeLookupResponse> lookupZipCode(
    ZipCodeLookupRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/addresses/v3/zipcode',
      queryParameters: request.toQueryParameters(),
    );
    return ZipCodeLookupResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}
