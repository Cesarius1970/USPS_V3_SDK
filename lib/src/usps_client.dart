import 'dart:math' as math;

import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';

import 'addresses/addresses_client.dart';
import 'core/oauth_token_provider.dart';
import 'core/usps_client_config.dart';
import 'core/usps_http_transport.dart';
import 'labels/domestic_labels_client.dart';
import 'labels/international_labels_client.dart';
import 'locations/locations_client.dart';
import 'payments/payments_client.dart';
import 'pickup/pickup_client.dart';
import 'prices/international_prices_client.dart';
import 'prices/prices_client.dart';
import 'scan_forms/scan_forms_client.dart';
import 'service_standards/service_standards_client.dart';
import 'shipping_options/shipping_options_client.dart';
import 'tracking/tracking_client.dart';

/// Main entry point for interacting with the USPS v3 REST APIs.
///
/// Manages OAuth 2.0 authentication, HTTP transport lifecycle, and resource
/// sub-clients. Call [close] when the client is no longer needed to release
/// internally created HTTP resources.
final class UspsClient {
  /// Immutable configuration used by this client.
  final UspsClientConfig config;

  final OAuthTokenProvider _tokenProvider;
  final UspsHttpTransport _transport;

  /// USPS Addresses v3 sub-client (`/addresses/v3`).
  late final AddressesClient addresses = AddressesClient(_transport);

  /// USPS Locations v3 sub-client (`/locations/v3`).
  late final LocationsClient locations = LocationsClient(_transport);

  /// USPS Domestic Prices v3 sub-client (`/prices/v3`).
  late final PricesClient prices = PricesClient(_transport);

  /// USPS International Prices v3 sub-client (`/international-prices/v3`).
  late final InternationalPricesClient internationalPrices =
      InternationalPricesClient(_transport);

  /// USPS Tracking v3 sub-client (`/tracking/v3`).
  late final TrackingClient tracking = TrackingClient(_transport);

  /// USPS Carrier Pickup v3 sub-client (`/pickup/v3`).
  late final PickupClient pickup = PickupClient(_transport);

  /// USPS SCAN Form v3 sub-client (`/scan-forms/v3`).
  late final ScanFormsClient scanForms = ScanFormsClient(_transport);

  /// USPS Payments v3 sub-client (`/payments/v3`).
  late final PaymentsClient payments = PaymentsClient(_transport);

  /// USPS Domestic Labels v3 sub-client (`/labels/v3`).
  late final DomesticLabelsClient labels = DomesticLabelsClient(_transport);

  /// USPS International Labels v3 sub-client (`/international-labels/v3`).
  late final InternationalLabelsClient internationalLabels =
      InternationalLabelsClient(_transport);

  /// USPS Domestic & International Service Standards v3 sub-client.
  late final ServiceStandardsClient serviceStandards = ServiceStandardsClient(
    _transport,
  );

  /// USPS Shipping Options v3 sub-client (`/shipments/v3`).
  late final ShippingOptionsClient shippingOptions = ShippingOptionsClient(
    _transport,
  );

  /// Creates a [UspsClient] with the given [config].
  ///
  /// An optional [httpClient] may be supplied for custom connection pooling or
  /// testing (e.g. `MockClient`). When [httpClient] is provided, the caller
  /// retains ownership and [close] will not close it.
  factory UspsClient(
    UspsClientConfig config, {
    http.Client? httpClient,
    @visibleForTesting DateTime Function()? clock,
    @visibleForTesting Future<void> Function(Duration)? delay,
    @visibleForTesting math.Random? random,
  }) {
    final resolvedClient = httpClient ?? http.Client();
    final ownsHttpClient = httpClient == null;
    final tokenProvider = OAuthTokenProvider(
      config: config,
      httpClient: resolvedClient,
      clock: clock,
    );
    final transport = UspsHttpTransport(
      config: config,
      httpClient: resolvedClient,
      ownsHttpClient: ownsHttpClient,
      tokenProvider: tokenProvider,
      delay: delay,
      random: random,
      clock: clock,
    );
    return UspsClient._(config, tokenProvider, transport);
  }

  UspsClient._(this.config, this._tokenProvider, this._transport);

  /// Exposes the internal HTTP transport for resource sub-clients.
  @internal
  UspsHttpTransport get transport => _transport;

  /// Exposes the OAuth2 token provider for testing and diagnostics.
  @visibleForTesting
  OAuthTokenProvider get tokenProvider => _tokenProvider;

  /// Closes underlying HTTP resources owned by this client.
  void close() => _transport.close();
}
