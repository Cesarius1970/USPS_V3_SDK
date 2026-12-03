import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../core/usps_http_transport.dart';
import 'tracking_models.dart';

/// Client for the USPS Tracking v3 REST API (`/tracking/v3`).
final class TrackingClient {
  final UspsHttpTransport _transport;

  /// Creates a [TrackingClient].
  const TrackingClient(this._transport);

  /// Retrieves tracking status and optional event history for [trackingNumber].
  ///
  /// Calls `GET /tracking/v3/tracking/{trackingNumber}`.
  Future<TrackingStatusResponse> getStatus(
    String trackingNumber, {
    TrackingExpand expand = TrackingExpand.detail,
  }) async {
    final normalized = trackingNumber.trim();
    if (normalized.isEmpty) {
      throw const UspsValidationException(
        'trackingNumber is required.',
        field: 'trackingNumber',
      );
    }
    final json = await _transport.sendJson(
      'GET',
      '/tracking/v3/tracking/${Uri.encodeComponent(normalized)}',
      queryParameters: <String, dynamic>{'expand': expand.value},
    );
    return TrackingStatusResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Registers email or SMS tracking notifications for [trackingNumber].
  ///
  /// Calls `POST /tracking/v3/tracking/{trackingNumber}/notifications`.
  Future<TrackingActionResponse> createNotification(
    String trackingNumber,
    TrackingNotificationRequest request,
  ) async {
    final normalized = trackingNumber.trim();
    if (normalized.isEmpty) {
      throw const UspsValidationException(
        'trackingNumber is required.',
        field: 'trackingNumber',
      );
    }
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/tracking/v3/tracking/${Uri.encodeComponent(normalized)}/notifications',
      body: request.toJson(),
    );
    return TrackingActionResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Requests Proof of Delivery for [trackingNumber].
  ///
  /// Calls `POST /tracking/v3/tracking/{trackingNumber}/proof-of-delivery`.
  Future<TrackingActionResponse> requestProofOfDelivery(
    String trackingNumber,
    ProofOfDeliveryRequest request,
  ) async {
    final normalized = trackingNumber.trim();
    if (normalized.isEmpty) {
      throw const UspsValidationException(
        'trackingNumber is required.',
        field: 'trackingNumber',
      );
    }
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/tracking/v3/tracking/${Uri.encodeComponent(normalized)}/proof-of-delivery',
      body: request.toJson(),
    );
    return TrackingActionResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}
