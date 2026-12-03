import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../core/usps_http_transport.dart';
import 'label_models.dart';

/// Client for the USPS International Labels v3 REST API
/// (`/international-labels/v3`).
final class InternationalLabelsClient {
  final UspsHttpTransport _transport;

  /// Creates an [InternationalLabelsClient].
  const InternationalLabelsClient(this._transport);

  /// Generates an international shipping label
  /// (`POST /international-labels/v3/international-label`).
  Future<LabelResponse> createLabel(
    InternationalLabelRequest request, {
    required String paymentAuthorizationToken,
  }) async {
    request.validate();
    if (paymentAuthorizationToken.trim().isEmpty) {
      throw const UspsValidationException(
        'paymentAuthorizationToken is required.',
        field: 'paymentAuthorizationToken',
      );
    }
    final response = await _transport.sendRaw(
      'POST',
      '/international-labels/v3/international-label',
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json, multipart/form-data',
        'X-Payment-Authorization-Token': paymentAuthorizationToken,
      },
      body: request.toJson(),
    );
    return LabelResponse.fromHttpResponse(response);
  }

  /// Reprints an international shipping label
  /// (`POST /international-labels/v3/international-label-reprint/{trackingNumber}`).
  Future<LabelResponse> reprintLabel(
    String trackingNumber, [
    LabelReprintRequest request = const LabelReprintRequest(),
  ]) async {
    final normalized = _requireTrackingNumber(trackingNumber);
    final response = await _transport.sendRaw(
      'POST',
      '/international-labels/v3/international-label-reprint/${Uri.encodeComponent(normalized)}',
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json, multipart/form-data',
      },
      body: request.toJson(),
    );
    return LabelResponse.fromHttpResponse(response);
  }

  /// Cancels or requests a refund for an international shipping label
  /// (`DELETE /international-labels/v3/international-label/{trackingNumber}`).
  Future<CancelLabelResponse> cancelLabel(String trackingNumber) async {
    final normalized = _requireTrackingNumber(trackingNumber);
    final json = await _transport.sendJson(
      'DELETE',
      '/international-labels/v3/international-label/${Uri.encodeComponent(normalized)}',
    );
    return CancelLabelResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}

String _requireTrackingNumber(String trackingNumber) {
  final normalized = trackingNumber.trim();
  if (normalized.isEmpty) {
    throw const UspsValidationException(
      'trackingNumber is required.',
      field: 'trackingNumber',
    );
  }
  return normalized;
}
