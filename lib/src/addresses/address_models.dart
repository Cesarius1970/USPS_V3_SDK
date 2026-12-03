import '../core/json_helpers.dart';
import '../core/usps_exception.dart';

/// Delivery Point Validation (DPV) confirmation code returned by USPS CASS.
enum DpvConfirmation {
  /// Primary and (if required) secondary numbers are confirmed deliverable.
  confirmed('Y'),

  /// Primary street exists, but secondary unit information is missing.
  missingSecondary('D'),

  /// Primary street exists, but secondary unit is unconfirmed or invalid.
  invalidSecondary('S'),

  /// Address is not recognized as a valid USPS delivery point.
  notConfirmed('N'),

  /// Unrecognized DPV code returned by the API.
  unknown('UNKNOWN');

  /// Raw USPS API string code.
  final String code;

  const DpvConfirmation(this.code);

  /// Parses a [DpvConfirmation] from a raw USPS code string.
  factory DpvConfirmation.fromCode(String? raw) {
    if (raw == null) return DpvConfirmation.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final value in values) {
      if (value.code == normalized) return value;
    }
    return DpvConfirmation.unknown;
  }
}

/// Standardized USPS postal address structure.
final class PostalAddress {
  /// Primary street number and street name.
  final String? streetAddress;

  /// Apartment, suite, or unit designator.
  final String? secondaryAddress;

  /// Standardized city name.
  final String? city;

  /// Two-letter US state or territory code.
  final String? state;

  /// Puerto Rico urbanization name, when applicable.
  final String? urbanization;

  /// Five-digit postal ZIP code.
  final String? zipCode;

  /// Four-digit ZIP+4 add-on code.
  final String? zipPlus4;

  /// Creates a [PostalAddress].
  const PostalAddress({
    this.streetAddress,
    this.secondaryAddress,
    this.city,
    this.state,
    this.urbanization,
    this.zipCode,
    this.zipPlus4,
  });

  /// Parses a [PostalAddress] from a JSON map.
  factory PostalAddress.fromJson(Map<String, dynamic> json) => PostalAddress(
        streetAddress: json['streetAddress']?.toString(),
        secondaryAddress: json['secondaryAddress']?.toString(),
        city: json['city']?.toString(),
        state: json['state']?.toString(),
        urbanization: json['urbanization']?.toString(),
        zipCode: json['ZIPCode']?.toString(),
        zipPlus4: json['ZIPPlus4']?.toString(),
      );

  /// Serializes this [PostalAddress] to a JSON map.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'streetAddress': streetAddress,
        'secondaryAddress': secondaryAddress,
        'city': city,
        'state': state,
        'urbanization': urbanization,
        'ZIPCode': zipCode,
        'ZIPPlus4': zipPlus4,
      });
}

/// Technical delivery metadata returned by USPS address validation.
final class AddressAdditionalInfo {
  /// Two-digit delivery point barcode digits.
  final String? deliveryPoint;

  /// Carrier route identifier (e.g. `C001`).
  final String? carrierRoute;

  /// Delivery Point Validation status.
  final DpvConfirmation dpvConfirmation;

  /// Whether the address is a Commercial Mail Receiving Agency (CMRA).
  final bool? dpvCmra;

  /// Whether the address is classified as commercial/business.
  final bool? business;

  /// Whether the address is flagged as vacant.
  final bool? vacant;

  /// Creates an [AddressAdditionalInfo].
  const AddressAdditionalInfo({
    this.deliveryPoint,
    this.carrierRoute,
    this.dpvConfirmation = DpvConfirmation.unknown,
    this.dpvCmra,
    this.business,
    this.vacant,
  });

  /// Parses an [AddressAdditionalInfo] from a JSON map.
  factory AddressAdditionalInfo.fromJson(Map<String, dynamic> json) =>
      AddressAdditionalInfo(
        deliveryPoint: json['deliveryPoint']?.toString(),
        carrierRoute: json['carrierRoute']?.toString(),
        dpvConfirmation: DpvConfirmation.fromCode(
          json['DPVConfirmation']?.toString(),
        ),
        dpvCmra: asBool(json['DPVCMRA']),
        business: asBool(json['business']),
        vacant: asBool(json['vacant']),
      );
}

/// Address correction or match notice returned by USPS.
final class AddressNotice {
  /// USPS notice code.
  final String? code;

  /// Human-readable description of the notice.
  final String? text;

  /// Creates an [AddressNotice].
  const AddressNotice({this.code, this.text});

  /// Parses an [AddressNotice] from a JSON map.
  factory AddressNotice.fromJson(Map<String, dynamic> json) => AddressNotice(
        code: json['code']?.toString(),
        text: json['text']?.toString(),
      );
}

/// Request parameters for `GET /addresses/v3/address`.
final class AddressValidationRequest {
  /// Optional business or firm name.
  final String? firm;

  /// Required primary street address.
  final String streetAddress;

  /// Optional apartment, suite, or unit number.
  final String? secondaryAddress;

  /// City name (required if [zipCode] is omitted).
  final String? city;

  /// Two-letter state code (required if [zipCode] is omitted).
  final String? state;

  /// Optional Puerto Rico urbanization.
  final String? urbanization;

  /// Five-digit ZIP code (required if [city] and [state] are omitted).
  final String? zipCode;

  /// Optional four-digit ZIP+4 add-on.
  final String? zipPlus4;

  /// Creates an [AddressValidationRequest].
  const AddressValidationRequest({
    this.firm,
    required this.streetAddress,
    this.secondaryAddress,
    this.city,
    this.state,
    this.urbanization,
    this.zipCode,
    this.zipPlus4,
  });

  /// Validates required parameters before sending the request.
  void validate() {
    if (streetAddress.trim().isEmpty) {
      throw const UspsValidationException(
        'streetAddress is required.',
        field: 'streetAddress',
      );
    }
    final hasCityState = (city?.trim().isNotEmpty ?? false) &&
        (state?.trim().isNotEmpty ?? false);
    final hasZip = zipCode?.trim().isNotEmpty ?? false;
    if (!hasCityState && !hasZip) {
      throw const UspsValidationException(
        'Either city + state or zipCode must be provided.',
        field: 'city',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'firm': firm,
        'streetAddress': streetAddress,
        'secondaryAddress': secondaryAddress,
        'city': city,
        'state': state,
        'urbanization': urbanization,
        'ZIPCode': zipCode,
        'ZIPPlus4': zipPlus4,
      });
}

/// Response from `GET /addresses/v3/address`.
final class AddressValidationResponse {
  /// Standardized firm or business name, if any.
  final String? firm;

  /// Standardized postal address.
  final PostalAddress address;

  /// Technical delivery validation metadata.
  final AddressAdditionalInfo? additionalInfo;

  /// Corrections applied or needed on the input address.
  final List<AddressNotice> corrections;

  /// Match quality notices returned by USPS.
  final List<AddressNotice> matches;

  /// Warning messages returned by USPS.
  final List<String> warnings;

  /// Creates an [AddressValidationResponse].
  AddressValidationResponse({
    this.firm,
    required this.address,
    this.additionalInfo,
    List<AddressNotice> corrections = const [],
    List<AddressNotice> matches = const [],
    List<String> warnings = const [],
  })  : corrections = List<AddressNotice>.unmodifiable(corrections),
        matches = List<AddressNotice>.unmodifiable(matches),
        warnings = List<String>.unmodifiable(warnings);

  /// Parses an [AddressValidationResponse] from a JSON map.
  factory AddressValidationResponse.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['address']) ?? const <String, dynamic>{};
    final infoMap = asJsonMap(json['additionalInfo']);
    return AddressValidationResponse(
      firm: json['firm']?.toString(),
      address: PostalAddress.fromJson(addressMap),
      additionalInfo:
          infoMap == null ? null : AddressAdditionalInfo.fromJson(infoMap),
      corrections: asJsonList(
        json['corrections'],
      )
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(AddressNotice.fromJson)
          .toList(),
      matches: asJsonList(
        json['matches'],
      )
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(AddressNotice.fromJson)
          .toList(),
      warnings: asJsonList(json['warnings']).map((e) => e.toString()).toList(),
    );
  }
}

/// Response from `GET /addresses/v3/city-state`.
final class CityStateResponse {
  /// Standardized city name.
  final String city;

  /// Two-letter state code.
  final String state;

  /// Five-digit ZIP code.
  final String zipCode;

  /// Creates a [CityStateResponse].
  const CityStateResponse({
    required this.city,
    required this.state,
    required this.zipCode,
  });

  /// Parses a [CityStateResponse] from a JSON map.
  factory CityStateResponse.fromJson(Map<String, dynamic> json) =>
      CityStateResponse(
        city: json['city']?.toString() ?? '',
        state: json['state']?.toString() ?? '',
        zipCode: json['ZIPCode']?.toString() ?? '',
      );
}

/// Request parameters for `GET /addresses/v3/zipcode`.
final class ZipCodeLookupRequest {
  /// Optional business or firm name.
  final String? firm;

  /// Required primary street address.
  final String streetAddress;

  /// Optional apartment, suite, or unit number.
  final String? secondaryAddress;

  /// Required city name.
  final String city;

  /// Required two-letter state code.
  final String state;

  /// Optional five-digit ZIP code.
  final String? zipCode;

  /// Optional four-digit ZIP+4 add-on.
  final String? zipPlus4;

  /// Creates a [ZipCodeLookupRequest].
  const ZipCodeLookupRequest({
    this.firm,
    required this.streetAddress,
    this.secondaryAddress,
    required this.city,
    required this.state,
    this.zipCode,
    this.zipPlus4,
  });

  /// Validates required parameters before sending the request.
  void validate() {
    if (streetAddress.trim().isEmpty) {
      throw const UspsValidationException(
        'streetAddress is required.',
        field: 'streetAddress',
      );
    }
    if (city.trim().isEmpty) {
      throw const UspsValidationException('city is required.', field: 'city');
    }
    if (state.trim().isEmpty) {
      throw const UspsValidationException('state is required.', field: 'state');
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'firm': firm,
        'streetAddress': streetAddress,
        'secondaryAddress': secondaryAddress,
        'city': city,
        'state': state,
        'ZIPCode': zipCode,
        'ZIPPlus4': zipPlus4,
      });
}

/// Response from `GET /addresses/v3/zipcode`.
final class ZipCodeLookupResponse {
  /// Optional firm name.
  final String? firm;

  /// Resolved postal address including ZIPCode and ZIPPlus4.
  final PostalAddress address;

  /// Creates a [ZipCodeLookupResponse].
  const ZipCodeLookupResponse({this.firm, required this.address});

  /// Parses a [ZipCodeLookupResponse] from a JSON map.
  factory ZipCodeLookupResponse.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['address']) ?? const <String, dynamic>{};
    return ZipCodeLookupResponse(
      firm: json['firm']?.toString(),
      address: PostalAddress.fromJson(addressMap),
    );
  }
}
