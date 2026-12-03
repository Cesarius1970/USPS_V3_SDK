import '../core/json_helpers.dart';
import '../core/usps_http_transport.dart';
import 'prices_models.dart';

/// Client for the USPS International Prices v3 REST API
/// (`/international-prices/v3`).
final class InternationalPricesClient {
  final UspsHttpTransport _transport;

  /// Creates an [InternationalPricesClient].
  const InternationalPricesClient(this._transport);

  /// Searches for an international base rate
  /// (`POST /international-prices/v3/base-rates/search`).
  Future<RatesSearchResponse> searchBaseRates(
    InternationalBaseRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/international-prices/v3/base-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for a list of international base rates
  /// (`POST /international-prices/v3/base-rates-list/search`).
  Future<RatesSearchResponse> searchBaseRatesList(
    InternationalBaseRatesListRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/international-prices/v3/base-rates-list/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for international total rates including extra services and fees
  /// (`POST /international-prices/v3/total-rates/search`).
  Future<RatesSearchResponse> searchTotalRates(
    InternationalTotalRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/international-prices/v3/total-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for international extra service rates
  /// (`POST /international-prices/v3/extra-service-rates/search`).
  Future<RatesSearchResponse> searchExtraServiceRates(
    InternationalExtraServiceRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/international-prices/v3/extra-service-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for international letter rates
  /// (`POST /international-prices/v3/letter-rates/search`).
  Future<RatesSearchResponse> searchLetterRates(
    InternationalLetterRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/international-prices/v3/letter-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}
