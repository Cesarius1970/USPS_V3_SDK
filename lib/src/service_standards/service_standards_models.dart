import '../addresses/address_models.dart';
import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../prices/prices_enums.dart';

/// Request parameters for `GET /service-standards/v3/estimates` and
/// `GET /service-standards/v3/standards`.
final class ServiceStandardsRequest {
  /// Origin 5-digit ZIP code.
  final String originZipCode;

  /// Destination 5-digit ZIP code.
  final String destinationZipCode;

  /// Acceptance date (`YYYY-MM-DD`, required by `/estimates`).
  final String? acceptanceDate;

  /// Optional mail class filter.
  final MailClass? mailClass;

  /// Optional destination type (e.g. `HOLD_FOR_PICKUP`, `STREET`).
  final String? destinationType;

  /// Optional service type codes (e.g. `['925']`).
  final List<String>? serviceTypeCodes;

  /// Creates a [ServiceStandardsRequest].
  const ServiceStandardsRequest({
    required this.originZipCode,
    required this.destinationZipCode,
    this.acceptanceDate,
    this.mailClass,
    this.destinationType,
    this.serviceTypeCodes,
  });

  /// Validates required ZIP codes (and [acceptanceDate] when [requireAcceptanceDate] is `true`).
  void validate({bool requireAcceptanceDate = false}) {
    if (originZipCode.trim().isEmpty) {
      throw const UspsValidationException(
        'originZipCode is required.',
        field: 'originZipCode',
      );
    }
    if (destinationZipCode.trim().isEmpty) {
      throw const UspsValidationException(
        'destinationZipCode is required.',
        field: 'destinationZipCode',
      );
    }
    if (requireAcceptanceDate &&
        (acceptanceDate == null || acceptanceDate!.trim().isEmpty)) {
      throw const UspsValidationException(
        'acceptanceDate is required for estimates.',
        field: 'acceptanceDate',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'destinationZIPCode': destinationZipCode,
        'acceptanceDate': acceptanceDate,
        'mailClass': mailClass?.value,
        'destinationType': destinationType,
        'serviceTypeCodes': serviceTypeCodes?.join(','),
      });
}

/// Delivery date projection inside a [ServiceStandardResult].
final class ServiceStandardDelivery {
  /// Scheduled delivery date (`YYYY-MM-DD`).
  final String? scheduledDeliveryDate;

  /// Creates a [ServiceStandardDelivery].
  const ServiceStandardDelivery({this.scheduledDeliveryDate});

  /// Parses a [ServiceStandardDelivery] from a JSON map.
  factory ServiceStandardDelivery.fromJson(Map<String, dynamic> json) =>
      ServiceStandardDelivery(
        scheduledDeliveryDate: json['scheduledDeliveryDate']?.toString(),
      );
}

/// Acceptance facility information inside a [ServiceStandardResult].
final class AcceptanceLocation {
  /// Facility type (e.g. `POST OFFICE`).
  final String? facilityType;

  /// Facility street address.
  final PostalAddress address;

  /// Creates an [AcceptanceLocation].
  const AcceptanceLocation({this.facilityType, required this.address});

  /// Parses an [AcceptanceLocation] from a JSON map.
  factory AcceptanceLocation.fromJson(Map<String, dynamic> json) =>
      AcceptanceLocation(
        facilityType: json['facilityType']?.toString(),
        address: PostalAddress.fromJson(json),
      );
}

/// Domestic service standard or delivery estimate entry.
final class ServiceStandardResult {
  /// Mail class.
  final MailClass mailClass;

  /// Raw mail class string.
  final String? rawMailClass;

  /// Expected transit days (e.g. `2`).
  final int? serviceStandard;

  /// Human-readable service standard message (e.g. `2-Day`).
  final String? serviceStandardMessage;

  /// Delivery projection details.
  final ServiceStandardDelivery? delivery;

  /// Acceptance location details, if provided.
  final AcceptanceLocation? acceptanceLocations;

  /// Creates a [ServiceStandardResult].
  const ServiceStandardResult({
    this.mailClass = MailClass.unknown,
    this.rawMailClass,
    this.serviceStandard,
    this.serviceStandardMessage,
    this.delivery,
    this.acceptanceLocations,
  });

  /// Parses a [ServiceStandardResult] from a JSON map.
  factory ServiceStandardResult.fromJson(Map<String, dynamic> json) {
    final rawMail = json['mailClass']?.toString();
    final deliveryMap = asJsonMap(json['delivery']);
    final acceptMap = asJsonMap(json['acceptanceLocations']);
    return ServiceStandardResult(
      mailClass: MailClass.fromValue(rawMail),
      rawMailClass: rawMail,
      serviceStandard: asInt(json['serviceStandard']),
      serviceStandardMessage: json['serviceStandardMessage']?.toString(),
      delivery: deliveryMap == null
          ? null
          : ServiceStandardDelivery.fromJson(deliveryMap),
      acceptanceLocations:
          acceptMap == null ? null : AcceptanceLocation.fromJson(acceptMap),
    );
  }
}

/// Request parameters for
/// `GET /international-service-standard/v3/international-service-standard`.
final class InternationalServiceStandardRequest {
  /// ISO 3166-1 alpha-2 destination country code (e.g. `CA`).
  final String countryCode;

  /// International mail class.
  final MailClass mailClass;

  /// Creates an [InternationalServiceStandardRequest].
  const InternationalServiceStandardRequest({
    required this.countryCode,
    required this.mailClass,
  });

  /// Validates required fields before sending.
  void validate() {
    if (countryCode.trim().isEmpty) {
      throw const UspsValidationException(
        'countryCode is required.',
        field: 'countryCode',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => <String, dynamic>{
        'countryCode': countryCode,
        'mailClass': mailClass.value,
      };
}

/// Response from
/// `GET /international-service-standard/v3/international-service-standard`.
final class InternationalServiceStandardResponse {
  /// Destination country code.
  final String? countryCode;

  /// International mail class.
  final MailClass mailClass;

  /// Human-readable international service standard message.
  final String? serviceStandardMessage;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Creates an [InternationalServiceStandardResponse].
  InternationalServiceStandardResponse({
    this.countryCode,
    this.mailClass = MailClass.unknown,
    this.serviceStandardMessage,
    Map<String, dynamic> raw = const {},
  }) : raw = Map<String, dynamic>.unmodifiable(raw);

  /// Parses an [InternationalServiceStandardResponse] from a JSON map.
  factory InternationalServiceStandardResponse.fromJson(
    Map<String, dynamic> json,
  ) =>
      InternationalServiceStandardResponse(
        countryCode: json['countryCode']?.toString(),
        mailClass: MailClass.fromValue(json['mailClass']?.toString()),
        serviceStandardMessage: json['serviceStandardMessage']?.toString() ??
            json['message']?.toString(),
        raw: json,
      );
}
