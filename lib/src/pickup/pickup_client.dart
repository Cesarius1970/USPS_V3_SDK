import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../core/usps_http_transport.dart';
import 'pickup_models.dart';

/// Client for the USPS Carrier Pickup v3 REST API (`/pickup/v3`).
final class PickupClient {
  final UspsHttpTransport _transport;

  /// Creates a [PickupClient].
  const PickupClient(this._transport);

  /// Checks whether an address is eligible for USPS Carrier Pickup.
  ///
  /// Calls `GET /pickup/v3/carrier-pickup/eligibility`.
  Future<PickupEligibilityResponse> checkEligibility(
    PickupEligibilityRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/pickup/v3/carrier-pickup/eligibility',
      queryParameters: request.toQueryParameters(),
    );
    return PickupEligibilityResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Schedules a new USPS Carrier Pickup.
  ///
  /// Calls `POST /pickup/v3/carrier-pickup`.
  Future<CarrierPickupResponse> schedulePickup(
    CreatePickupRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/pickup/v3/carrier-pickup',
      body: request.toJson(),
    );
    return CarrierPickupResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Retrieves details for an existing carrier pickup by [confirmationNumber].
  ///
  /// Calls `GET /pickup/v3/carrier-pickup/{confirmationNumber}`.
  Future<CarrierPickupResponse> getPickup(String confirmationNumber) async {
    final normalized = confirmationNumber.trim();
    if (normalized.isEmpty) {
      throw const UspsValidationException(
        'confirmationNumber is required.',
        field: 'confirmationNumber',
      );
    }
    final json = await _transport.sendJson(
      'GET',
      '/pickup/v3/carrier-pickup/${Uri.encodeComponent(normalized)}',
    );
    return CarrierPickupResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Updates an existing carrier pickup.
  ///
  /// Calls `PUT /pickup/v3/carrier-pickup/{confirmationNumber}`.
  Future<CarrierPickupResponse> updatePickup(
    UpdatePickupRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'PUT',
      '/pickup/v3/carrier-pickup/${Uri.encodeComponent(request.confirmationNumber.trim())}',
      body: request.toJson(),
    );
    return CarrierPickupResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Cancels an existing carrier pickup by [confirmationNumber].
  ///
  /// Calls `DELETE /pickup/v3/carrier-pickup/{confirmationNumber}`.
  Future<void> cancelPickup(String confirmationNumber) async {
    final normalized = confirmationNumber.trim();
    if (normalized.isEmpty) {
      throw const UspsValidationException(
        'confirmationNumber is required.',
        field: 'confirmationNumber',
      );
    }
    await _transport.sendJson(
      'DELETE',
      '/pickup/v3/carrier-pickup/${Uri.encodeComponent(normalized)}',
    );
  }
}
