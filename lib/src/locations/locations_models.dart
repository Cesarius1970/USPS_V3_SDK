import '../addresses/address_models.dart';
import '../core/json_helpers.dart';
import '../core/usps_exception.dart';

/// Geographic coordinates of a USPS facility.
final class GeoCoordinates {
  /// Latitude in decimal degrees.
  final double latitude;

  /// Longitude in decimal degrees.
  final double longitude;

  /// Creates a [GeoCoordinates].
  const GeoCoordinates({required this.latitude, required this.longitude});

  /// Parses [GeoCoordinates] from a JSON map.
  factory GeoCoordinates.fromJson(Map<String, dynamic> json) => GeoCoordinates(
        latitude: asDouble(json['latitude']) ?? 0.0,
        longitude: asDouble(json['longitude']) ?? 0.0,
      );
}

/// Phone and fax contact numbers for a USPS facility.
final class FacilityPhoneNumbers {
  /// Voice phone number.
  final String? phone;

  /// Fax number.
  final String? fax;

  /// Creates a [FacilityPhoneNumbers].
  const FacilityPhoneNumbers({this.phone, this.fax});

  /// Parses [FacilityPhoneNumbers] from a JSON map.
  factory FacilityPhoneNumbers.fromJson(Map<String, dynamic> json) =>
      FacilityPhoneNumbers(
        phone: json['phone']?.toString(),
        fax: json['fax']?.toString(),
      );
}

/// Holiday or special operating hours entry for a USPS facility.
final class FacilitySpecialHours {
  /// ISO date string (`YYYY-MM-DD`).
  final String? date;

  /// Whether the facility is open on [date].
  final bool? open;

  /// Creates a [FacilitySpecialHours].
  const FacilitySpecialHours({this.date, this.open});

  /// Parses [FacilitySpecialHours] from a JSON map.
  factory FacilitySpecialHours.fromJson(Map<String, dynamic> json) =>
      FacilitySpecialHours(
        date: json['date']?.toString(),
        open: asBool(json['open']),
      );
}

/// Passport service details at a USPS facility.
final class FacilityPassportInfo {
  /// Whether an appointment is required for passport services.
  final bool? appointmentRequired;

  /// Passport photo fee in USD, if offered.
  final double? photoCost;

  /// Creates a [FacilityPassportInfo].
  const FacilityPassportInfo({this.appointmentRequired, this.photoCost});

  /// Parses [FacilityPassportInfo] from a JSON map.
  factory FacilityPassportInfo.fromJson(Map<String, dynamic> json) =>
      FacilityPassportInfo(
        appointmentRequired: asBool(json['appointmentRequired']),
        photoCost: asDouble(json['photoCost']),
      );
}

/// Post Office retail facility returned by `GET /locations/v3/post-office-locations`.
final class PostOfficeLocation {
  /// Unique USPS facility identifier.
  final String? facilityId;

  /// Facility display name.
  final String? facilityName;

  /// Facility street address.
  final PostalAddress? facilityAddress;

  /// Geographic coordinates.
  final GeoCoordinates? geoCoordinates;

  /// Facility classification (e.g. `POST_OFFICE`).
  final String? postOfficeType;

  /// Distance in miles from the search center.
  final double? distance;

  /// Contact phone numbers.
  final FacilityPhoneNumbers? phoneNumbers;

  /// Whether the facility is temporarily closed.
  final bool? temporaryClosure;

  /// Special/holiday hours overrides.
  final List<FacilitySpecialHours> specialHours;

  /// Parking availability description.
  final String? parking;

  /// Passport service details.
  final FacilityPassportInfo? passports;

  /// IANA or US time zone identifier.
  final String? timeZone;

  /// Whether Daylight Saving Time is observed.
  final bool? dstObserved;

  /// Creates a [PostOfficeLocation].
  PostOfficeLocation({
    this.facilityId,
    this.facilityName,
    this.facilityAddress,
    this.geoCoordinates,
    this.postOfficeType,
    this.distance,
    this.phoneNumbers,
    this.temporaryClosure,
    List<FacilitySpecialHours> specialHours = const [],
    this.parking,
    this.passports,
    this.timeZone,
    this.dstObserved,
  }) : specialHours = List<FacilitySpecialHours>.unmodifiable(specialHours);

  /// Parses a [PostOfficeLocation] from a JSON map.
  factory PostOfficeLocation.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['facilityAddress']);
    final coordsMap = asJsonMap(json['geoCoordinates']);
    final phoneMap = asJsonMap(json['phoneNumbers']);
    final passportMap = asJsonMap(json['passports']);
    return PostOfficeLocation(
      facilityId: json['facilityId']?.toString(),
      facilityName: json['facilityName']?.toString(),
      facilityAddress:
          addressMap == null ? null : PostalAddress.fromJson(addressMap),
      geoCoordinates:
          coordsMap == null ? null : GeoCoordinates.fromJson(coordsMap),
      postOfficeType: json['postOfficeType']?.toString(),
      distance: asDouble(json['distance']),
      phoneNumbers:
          phoneMap == null ? null : FacilityPhoneNumbers.fromJson(phoneMap),
      temporaryClosure: asBool(json['temporaryClosure']),
      specialHours: asJsonList(json['specialHours'])
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(FacilitySpecialHours.fromJson)
          .toList(),
      parking: json['parking']?.toString(),
      passports: passportMap == null
          ? null
          : FacilityPassportInfo.fromJson(passportMap),
      timeZone: json['timeZone']?.toString(),
      dstObserved: asBool(json['DSTObserved'] ?? json['dstObserved']),
    );
  }
}

/// Request parameters for `GET /locations/v3/post-office-locations`.
final class PostOfficeLocationsRequest {
  /// Five-digit ZIP code around which to search.
  final String? zipCode;

  /// Search radius in miles.
  final int? radius;

  /// Optional city filter.
  final String? city;

  /// Optional two-letter state filter.
  final String? state;

  /// Optional street address filter.
  final String? streetAddress;

  /// Optional facility type filter.
  final String? type;

  /// Optional service filters.
  final List<String>? services;

  /// Creates a [PostOfficeLocationsRequest].
  const PostOfficeLocationsRequest({
    this.zipCode,
    this.radius,
    this.city,
    this.state,
    this.streetAddress,
    this.type,
    this.services,
  });

  /// Validates that at least [zipCode] or [city]+[state] is provided.
  void validate() {
    final hasZip = zipCode?.trim().isNotEmpty ?? false;
    final hasCityState = (city?.trim().isNotEmpty ?? false) &&
        (state?.trim().isNotEmpty ?? false);
    if (!hasZip && !hasCityState) {
      throw const UspsValidationException(
        'Either zipCode or city + state must be provided.',
        field: 'zipCode',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'ZIPCode': zipCode,
        'radius': radius,
        'city': city,
        'state': state,
        'streetAddress': streetAddress,
        'type': type,
        'services': services?.join(','),
      });
}

/// Accepted package configuration at a drop-off entry facility.
final class AcceptedPackageType {
  /// Mail class accepted at the facility.
  final String? mailClass;

  /// Processing category (e.g. `FLATS`, `NONSTANDARD`).
  final String? processingCategory;

  /// Palletization requirement (`YES`, `NO`, `BOTH`).
  final String? palletized;

  /// Creates an [AcceptedPackageType].
  const AcceptedPackageType({
    this.mailClass,
    this.processingCategory,
    this.palletized,
  });

  /// Parses an [AcceptedPackageType] from a JSON map.
  factory AcceptedPackageType.fromJson(Map<String, dynamic> json) =>
      AcceptedPackageType(
        mailClass: json['mailClass']?.toString(),
        processingCategory: json['processingCategory']?.toString(),
        palletized: json['palletized']?.toString(),
      );
}

/// Destination entry drop-off facility returned by `GET /locations/v3/dropoff-locations`.
final class DropoffLocation {
  /// USPS drop-shipment facility key.
  final String? dropShipmentKey;

  /// Facility display name.
  final String? facilityName;

  /// Facility street address.
  final PostalAddress? facilityAddress;

  /// Drop-site phone number.
  final String? dropSitePhoneNumber;

  /// Destination 3-digit or 5-digit ZIP prefix served by this facility.
  final String? destinationZipCode;

  /// Entry facility type (e.g. `DESTINATION_NETWORK_DISTRIBUTION_CENTER`).
  final String? destinationEntryFacilityType;

  /// Time zone identifier.
  final String? timeZone;

  /// Whether Daylight Saving Time is observed.
  final bool? dstObserved;

  /// Package types accepted at this drop-off location.
  final List<AcceptedPackageType> acceptedPackageTypes;

  /// Creates a [DropoffLocation].
  DropoffLocation({
    this.dropShipmentKey,
    this.facilityName,
    this.facilityAddress,
    this.dropSitePhoneNumber,
    this.destinationZipCode,
    this.destinationEntryFacilityType,
    this.timeZone,
    this.dstObserved,
    List<AcceptedPackageType> acceptedPackageTypes = const [],
  }) : acceptedPackageTypes = List<AcceptedPackageType>.unmodifiable(
          acceptedPackageTypes,
        );

  /// Parses a [DropoffLocation] from a JSON map.
  factory DropoffLocation.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['facilityAddress']);
    return DropoffLocation(
      dropShipmentKey: json['dropShipmentKey']?.toString(),
      facilityName: json['facilityName']?.toString(),
      facilityAddress:
          addressMap == null ? null : PostalAddress.fromJson(addressMap),
      dropSitePhoneNumber: json['dropSitePhoneNumber']?.toString(),
      destinationZipCode: json['destinationZIPCode']?.toString(),
      destinationEntryFacilityType:
          json['destinationEntryFacilityType']?.toString(),
      timeZone: json['timeZone']?.toString(),
      dstObserved: asBool(json['dstObserved'] ?? json['DSTObserved']),
      acceptedPackageTypes: asJsonList(json['acceptedPackageTypes'])
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(AcceptedPackageType.fromJson)
          .toList(),
    );
  }
}

/// Request parameters for `GET /locations/v3/dropoff-locations`.
final class DropoffLocationsRequest {
  /// Required mail class (e.g. `PARCEL_SELECT`).
  final String mailClass;

  /// Required destination 5-digit ZIP code.
  final String destinationZipCode;

  /// Optional processing category filter.
  final String? processingCategory;

  /// Optional palletized shipment indicator.
  final bool? palletized;

  /// Optional destination entry facility type filter.
  final String? destinationEntryFacilityType;

  /// Creates a [DropoffLocationsRequest].
  const DropoffLocationsRequest({
    required this.mailClass,
    required this.destinationZipCode,
    this.processingCategory,
    this.palletized,
    this.destinationEntryFacilityType,
  });

  /// Validates required parameters before sending the request.
  void validate() {
    if (mailClass.trim().isEmpty) {
      throw const UspsValidationException(
        'mailClass is required.',
        field: 'mailClass',
      );
    }
    if (destinationZipCode.trim().isEmpty) {
      throw const UspsValidationException(
        'destinationZipCode is required.',
        field: 'destinationZipCode',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'mailClass': mailClass,
        'destinationZIPCode': destinationZipCode,
        'processingCategory': processingCategory,
        'palletized': palletized,
        'destinationEntryFacilityType': destinationEntryFacilityType,
      });
}

/// Request parameters for `GET /locations/v3/parcel-locker-locations`.
final class ParcelLockerLocationsRequest {
  /// Five-digit ZIP code around which to search.
  final String? zipCode;

  /// Search radius in miles.
  final int? radius;

  /// Optional city filter.
  final String? city;

  /// Optional state filter.
  final String? state;

  /// Creates a [ParcelLockerLocationsRequest].
  const ParcelLockerLocationsRequest({
    this.zipCode,
    this.radius,
    this.city,
    this.state,
  });

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'ZIPCode': zipCode,
        'radius': radius,
        'city': city,
        'state': state,
      });
}

/// Parcel locker facility returned by `GET /locations/v3/parcel-locker-locations`.
final class ParcelLockerLocation {
  /// Unique facility identifier.
  final String? facilityId;

  /// Facility display name.
  final String? facilityName;

  /// Facility street address.
  final PostalAddress? facilityAddress;

  /// Distance in miles from search center.
  final double? distance;

  /// Geographic coordinates.
  final GeoCoordinates? geoCoordinates;

  /// Creates a [ParcelLockerLocation].
  const ParcelLockerLocation({
    this.facilityId,
    this.facilityName,
    this.facilityAddress,
    this.distance,
    this.geoCoordinates,
  });

  /// Parses a [ParcelLockerLocation] from a JSON map.
  factory ParcelLockerLocation.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['facilityAddress']);
    final coordsMap = asJsonMap(json['geoCoordinates']);
    return ParcelLockerLocation(
      facilityId: json['facilityId']?.toString(),
      facilityName: json['facilityName']?.toString(),
      facilityAddress:
          addressMap == null ? null : PostalAddress.fromJson(addressMap),
      distance: asDouble(json['distance']),
      geoCoordinates:
          coordsMap == null ? null : GeoCoordinates.fromJson(coordsMap),
    );
  }
}
