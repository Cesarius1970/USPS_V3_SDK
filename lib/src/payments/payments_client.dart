import '../core/json_helpers.dart';
import '../core/usps_http_transport.dart';
import 'payments_models.dart';

/// Client for the USPS Payments v3 REST API (`/payments/v3`).
final class PaymentsClient {
  final UspsHttpTransport _transport;

  /// Creates a [PaymentsClient].
  const PaymentsClient(this._transport);

  /// Creates a payment authorization token for domestic or international labels.
  ///
  /// Calls `POST /payments/v3/payment-authorization`.
  Future<PaymentAuthorizationToken> createPaymentAuthorization(
    PaymentAuthorizationRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/payments/v3/payment-authorization',
      body: request.toJson(),
    );
    return PaymentAuthorizationToken.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Queries a payment account's status and available funds.
  ///
  /// Calls `GET /payments/v3/payment-account/{accountNumber}`.
  Future<PaymentAccountInquiryResponse> inquireAccount(
    PaymentAccountInquiryRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/payments/v3/payment-account/${Uri.encodeComponent(request.accountNumber.trim())}',
      queryParameters: request.toQueryParameters(),
    );
    return PaymentAccountInquiryResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}
