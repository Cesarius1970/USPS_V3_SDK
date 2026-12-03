import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../core/usps_http_transport.dart';
import 'label_models.dart';

/// Client for the USPS Domestic Labels v3 REST API (`/labels/v3`).
final class DomesticLabelsClient {
  final UspsHttpTransport _transport;

  /// Creates a [DomesticLabelsClient].
  const DomesticLabelsClient(this._transport);

  /// Generates a domestic shipping label (`POST /labels/v3/label`).
  Future<LabelResponse> createLabel(
    DomesticLabelRequest request, {
    required String paymentAuthorizationToken,
  }) async {
    request.validate();
    _requirePaymentToken(paymentAuthorizationToken);
    final response = await _transport.sendRaw(
      'POST',
      '/labels/v3/label',
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json, multipart/form-data',
        'X-Payment-Authorization-Token': paymentAuthorizationToken,
      },
      body: request.toJson(),
    );
    return LabelResponse.fromHttpResponse(response);
  }

  /// Cancels or requests a refund for a domestic label
  /// (`DELETE /labels/v3/label/{trackingNumber}`).
  Future<CancelLabelResponse> cancelLabel(String trackingNumber) async {
    final normalized = _requireTrackingNumber(trackingNumber);
    final json = await _transport.sendJson(
      'DELETE',
      '/labels/v3/label/${Uri.encodeComponent(normalized)}',
    );
    return CancelLabelResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Edits an existing domestic label using JSON Patch
  /// (`PATCH /labels/v3/label/{trackingNumber}`).
  Future<LabelResponse> editLabel(
    String trackingNumber,
    List<JsonPatchOperation> operations, {
    required String paymentAuthorizationToken,
  }) async {
    final normalized = _requireTrackingNumber(trackingNumber);
    if (operations.isEmpty) {
      throw const UspsValidationException(
        'operations must not be empty.',
        field: 'operations',
      );
    }
    _requirePaymentToken(paymentAuthorizationToken);
    final response = await _transport.sendRaw(
      'PATCH',
      '/labels/v3/label/${Uri.encodeComponent(normalized)}',
      headers: <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json, multipart/form-data',
        'X-Payment-Authorization-Token': paymentAuthorizationToken,
      },
      body: operations.map((op) => op.toJson()).toList(growable: false),
    );
    return LabelResponse.fromHttpResponse(response);
  }

  /// Reprints a domestic shipping label
  /// (`POST /labels/v3/label-reprint/{trackingNumber}`).
  Future<LabelResponse> reprintLabel(
    String trackingNumber, [
    LabelReprintRequest request = const LabelReprintRequest(),
  ]) async {
    final normalized = _requireTrackingNumber(trackingNumber);
    final response = await _transport.sendRaw(
      'POST',
      '/labels/v3/label-reprint/${Uri.encodeComponent(normalized)}',
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json, multipart/form-data',
      },
      body: request.toJson(),
    );
    return LabelResponse.fromHttpResponse(response);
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

void _requirePaymentToken(String token) {
  if (token.trim().isEmpty) {
    throw const UspsValidationException(
      'paymentAuthorizationToken is required.',
      field: 'paymentAuthorizationToken',
    );
  }
}
