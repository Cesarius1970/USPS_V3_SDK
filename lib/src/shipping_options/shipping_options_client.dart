import '../core/json_helpers.dart';
import '../core/usps_http_transport.dart';
import 'shipping_options_models.dart';

/// Client for the USPS Shipping Options v3 REST API (`/shipments/v3`).
final class ShippingOptionsClient {
  final UspsHttpTransport _transport;

  /// Creates a [ShippingOptionsClient].
  const ShippingOptionsClient(this._transport);

  /// Searches available shipping options combining rates and delivery
  /// commitments (`POST /shipments/v3/options/search`).
  Future<ShippingOptionsResponse> searchOptions(
    ShippingOptionsRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/shipments/v3/options/search',
      body: request.toJson(),
    );
    return ShippingOptionsResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}
