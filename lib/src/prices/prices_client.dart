import '../core/json_helpers.dart';
import '../core/usps_http_transport.dart';
import 'prices_models.dart';

/// Client for the USPS Domestic Prices v3 REST API (`/prices/v3`).
final class PricesClient {
  final UspsHttpTransport _transport;

  /// Creates a [PricesClient].
  const PricesClient(this._transport);

  /// Searches for a domestic base rate (`POST /prices/v3/base-rates/search`).
  Future<RatesSearchResponse> searchBaseRates(
    DomesticBaseRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/prices/v3/base-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for a list of domestic base rates across mail classes
  /// (`POST /prices/v3/base-rates-list/search`).
  Future<RatesSearchResponse> searchBaseRatesList(
    DomesticBaseRatesListRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/prices/v3/base-rates-list/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for domestic total rates including extra services and fees
  /// (`POST /prices/v3/total-rates/search`).
  Future<RatesSearchResponse> searchTotalRates(
    DomesticTotalRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/prices/v3/total-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for domestic extra service rates
  /// (`POST /prices/v3/extra-service-rates/search`).
  Future<RatesSearchResponse> searchExtraServiceRates(
    DomesticExtraServiceRatesRequest request,
  ) async {
    final json = await _transport.sendJson(
      'POST',
      '/prices/v3/extra-service-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  /// Searches for domestic letter rates (`POST /prices/v3/letter-rates/search`).
  Future<RatesSearchResponse> searchLetterRates(
    DomesticLetterRatesRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'POST',
      '/prices/v3/letter-rates/search',
      body: request.toJson(),
    );
    return RatesSearchResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }
}
