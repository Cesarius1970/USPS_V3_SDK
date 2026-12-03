import '../core/json_helpers.dart';
import '../core/usps_http_transport.dart';
import 'service_standards_models.dart';

/// Client for USPS Domestic and International Service Standards v3 APIs.
final class ServiceStandardsClient {
  final UspsHttpTransport _transport;

  /// Creates a [ServiceStandardsClient].
  const ServiceStandardsClient(this._transport);

  /// Retrieves estimated delivery dates (`GET /service-standards/v3/estimates`).
  Future<List<ServiceStandardResult>> getEstimates(
    ServiceStandardsRequest request,
  ) async {
    request.validate(requireAcceptanceDate: true);
    final json = await _transport.sendJson(
      'GET',
      '/service-standards/v3/estimates',
      queryParameters: request.toQueryParameters(),
    );
    return _parseList(json);
  }

  /// Retrieves domestic transit-day standards (`GET /service-standards/v3/standards`).
  Future<List<ServiceStandardResult>> getStandards(
    ServiceStandardsRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/service-standards/v3/standards',
      queryParameters: request.toQueryParameters(),
    );
    return _parseList(json);
  }

  /// Retrieves international service standard message
  /// (`GET /international-service-standard/v3/international-service-standard`).
  Future<InternationalServiceStandardResponse> getInternationalStandard(
    InternationalServiceStandardRequest request,
  ) async {
    request.validate();
    final json = await _transport.sendJson(
      'GET',
      '/international-service-standard/v3/international-service-standard',
      queryParameters: request.toQueryParameters(),
    );
    return InternationalServiceStandardResponse.fromJson(
      asJsonMap(json) ?? const <String, dynamic>{},
    );
  }

  static List<ServiceStandardResult> _parseList(Object? json) {
    final items =
        json is List ? json : asJsonList(asJsonMap(json)?['serviceStandards']);
    return items
        .map(asJsonMap)
        .whereType<Map<String, dynamic>>()
        .map(ServiceStandardResult.fromJson)
        .toList(growable: false);
  }
}
