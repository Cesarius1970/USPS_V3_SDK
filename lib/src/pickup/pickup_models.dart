import '../addresses/address_models.dart';
import '../core/json_helpers.dart';
import '../core/usps_exception.dart';

/// Package type accepted in USPS Carrier Pickup requests.
enum PickupPackageType {
  /// Priority Mail Express.
  priorityMailExpress('PRIORITY_MAIL_EXPRESS'),

  /// Priority Mail.
  priorityMail('PRIORITY_MAIL'),

  /// USPS Ground Advantage.
  groundAdvantage('USPS_GROUND_ADVANTAGE'),

  /// International packages.
  international('INTERNATIONAL'),

  /// Other mail classes.
  other('OTHER'),

  /// Unrecognized package type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const PickupPackageType(this.value);

  /// Parses a [PickupPackageType] from a raw USPS string.
  factory PickupPackageType.fromValue(String? raw) {
    if (raw == null) return PickupPackageType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return PickupPackageType.unknown;
  }
}

/// Physical location where the carrier should pick up packages.
enum PickupLocationType {
  /// Front door.
  frontDoor('FRONT_DOOR'),

  /// Back door.
  backDoor('BACK_DOOR'),

  /// Side door.
  sideDoor('SIDE_DOOR'),

  /// Knock on door / ring bell.
  knockOnDoor('KNOCK_ON_DOOR'),

  /// Mail room.
  mailRoom('MAIL_ROOM'),

  /// Office.
  office('OFFICE'),

  /// Reception desk.
  reception('RECEPTION'),

  /// In or at mailbox.
  inOrAtMailbox('IN_OR_AT_MAILBOX'),

  /// Other location (specify in specialInstructions).
  other('OTHER'),

  /// Unrecognized location type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const PickupLocationType(this.value);

  /// Parses a [PickupLocationType] from a raw USPS string.
  factory PickupLocationType.fromValue(String? raw) {
    if (raw == null) return PickupLocationType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return PickupLocationType.unknown;
  }
}

/// Contact entry for a carrier pickup address.
final class PickupContact {
  /// Contact email address.
  final String? email;

  /// Contact mobile/phone number.
  final String? cellNumber;

  /// Creates a [PickupContact].
  const PickupContact({this.email, this.cellNumber});

  /// Parses a [PickupContact] from a JSON map.
  factory PickupContact.fromJson(Map<String, dynamic> json) => PickupContact(
        email: json['email']?.toString(),
        cellNumber: json['cellNumber']?.toString(),
      );

  /// Serializes to JSON.
  Map<String, dynamic> toJson() =>
      stripNulls(<String, dynamic>{'email': email, 'cellNumber': cellNumber});
}

/// Address and contact block for a carrier pickup request.
final class PickupAddress {
  /// First name.
  final String firstName;

  /// Last name.
  final String lastName;

  /// Optional business or firm name.
  final String? firm;

  /// Postal street address.
  final PostalAddress address;

  /// Contact details (email, phone).
  final List<PickupContact> contact;

  /// Creates a [PickupAddress].
  const PickupAddress({
    required this.firstName,
    required this.lastName,
    this.firm,
    required this.address,
    this.contact = const [],
  });

  /// Parses a [PickupAddress] from a JSON map.
  factory PickupAddress.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['address']) ?? const <String, dynamic>{};
    return PickupAddress(
      firstName: json['firstName']?.toString() ?? '',
      lastName: json['lastName']?.toString() ?? '',
      firm: json['firm']?.toString(),
      address: PostalAddress.fromJson(addressMap),
      contact: asJsonList(
        json['contact'],
      )
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(PickupContact.fromJson)
          .toList(),
    );
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'firstName': firstName,
        'lastName': lastName,
        'firm': firm,
        'address': address.toJson(),
        if (contact.isNotEmpty)
          'contact': contact.map((c) => c.toJson()).toList(growable: false),
      });
}

/// Package count grouped by [packageType] for carrier pickup.
final class PickupPackage {
  /// Package mail class/type.
  final PickupPackageType packageType;

  /// Number of packages of this type.
  final int packageCount;

  /// Creates a [PickupPackage].
  const PickupPackage({required this.packageType, required this.packageCount});

  /// Parses a [PickupPackage] from a JSON map.
  factory PickupPackage.fromJson(Map<String, dynamic> json) => PickupPackage(
        packageType:
            PickupPackageType.fromValue(json['packageType']?.toString()),
        packageCount: asInt(json['packageCount']) ?? 0,
      );

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'packageType': packageType.value,
        'packageCount': packageCount,
      };
}

/// Request parameters for `GET /pickup/v3/carrier-pickup/eligibility`.
final class PickupEligibilityRequest {
  /// Street address.
  final String streetAddress;

  /// Optional secondary address (apt/suite).
  final String? secondaryAddress;

  /// City name.
  final String city;

  /// Two-letter state code.
  final String state;

  /// Five-digit ZIP code.
  final String zipCode;

  /// Creates a [PickupEligibilityRequest].
  const PickupEligibilityRequest({
    required this.streetAddress,
    this.secondaryAddress,
    required this.city,
    required this.state,
    required this.zipCode,
  });

  /// Validates required fields before sending.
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
    if (zipCode.trim().isEmpty) {
      throw const UspsValidationException(
        'zipCode is required.',
        field: 'zipCode',
      );
    }
  }

  /// Converts parameters into HTTP query parameters.
  Map<String, dynamic> toQueryParameters() => stripNulls(<String, dynamic>{
        'streetAddress': streetAddress,
        'secondaryAddress': secondaryAddress,
        'city': city,
        'state': state,
        'ZIPCode': zipCode,
      });
}

/// Response from `GET /pickup/v3/carrier-pickup/eligibility`.
final class PickupEligibilityResponse {
  /// Whether the address is eligible for USPS Carrier Pickup.
  final bool? eligible;

  /// Standardized address returned by USPS, if provided.
  final PostalAddress? address;

  /// Additional eligibility messages or notes.
  final String? message;

  /// Creates a [PickupEligibilityResponse].
  const PickupEligibilityResponse({this.eligible, this.address, this.message});

  /// Parses a [PickupEligibilityResponse] from a JSON map.
  factory PickupEligibilityResponse.fromJson(Map<String, dynamic> json) {
    final addressMap = asJsonMap(json['address']);
    return PickupEligibilityResponse(
      eligible: asBool(json['carrierPickupEligible'] ?? json['eligible']),
      address: addressMap == null ? null : PostalAddress.fromJson(addressMap),
      message: json['message']?.toString(),
    );
  }
}

/// Request body for `POST /pickup/v3/carrier-pickup`.
final class CreatePickupRequest {
  /// Scheduled pickup date (`YYYY-MM-DD`).
  final String pickupDate;

  /// Pickup address and contact information.
  final PickupAddress pickupAddress;

  /// Packages to be picked up.
  final List<PickupPackage> packages;

  /// Total estimated weight in pounds.
  final double? estimatedWeight;

  /// Where the carrier should collect the packages.
  final PickupLocationType? packageLocation;

  /// Optional special instructions for the carrier.
  final String? specialInstructions;

  /// Creates a [CreatePickupRequest].
  const CreatePickupRequest({
    required this.pickupDate,
    required this.pickupAddress,
    required this.packages,
    this.estimatedWeight,
    this.packageLocation,
    this.specialInstructions,
  });

  /// Validates required fields before sending.
  void validate() {
    if (pickupDate.trim().isEmpty) {
      throw const UspsValidationException(
        'pickupDate is required.',
        field: 'pickupDate',
      );
    }
    if (packages.isEmpty) {
      throw const UspsValidationException(
        'packages must not be empty.',
        field: 'packages',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'pickupDate': pickupDate,
        'pickupAddress': pickupAddress.toJson(),
        'packages': packages.map((p) => p.toJson()).toList(growable: false),
        'estimatedWeight': estimatedWeight,
        'packageLocation': packageLocation?.value,
        'specialInstructions': specialInstructions,
      });
}

/// Request body for `PUT /pickup/v3/carrier-pickup/{confirmationNumber}`.
final class UpdatePickupRequest {
  /// Existing pickup confirmation number.
  final String confirmationNumber;

  /// Updated pickup date (`YYYY-MM-DD`).
  final String pickupDate;

  /// Full updated carrier pickup request payload.
  final CreatePickupRequest carrierPickupRequest;

  /// Creates an [UpdatePickupRequest].
  const UpdatePickupRequest({
    required this.confirmationNumber,
    required this.pickupDate,
    required this.carrierPickupRequest,
  });

  /// Validates required fields before sending.
  void validate() {
    if (confirmationNumber.trim().isEmpty) {
      throw const UspsValidationException(
        'confirmationNumber is required.',
        field: 'confirmationNumber',
      );
    }
    carrierPickupRequest.validate();
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'confirmationNumber': confirmationNumber,
        'pickupDate': pickupDate,
        'carrierPickupRequest': carrierPickupRequest.toJson(),
      };
}

/// Response from Carrier Pickup create, get, and update endpoints.
final class CarrierPickupResponse {
  /// Confirmation number assigned by USPS.
  final String? confirmationNumber;

  /// Scheduled pickup date (`YYYY-MM-DD`).
  final String? pickupDate;

  /// Pickup status (e.g. `SCHEDULED`, `CANCELLED`).
  final String? status;

  /// Pickup address and contact info.
  final PickupAddress? pickupAddress;

  /// Scheduled packages.
  final List<PickupPackage> packages;

  /// Estimated total weight in pounds.
  final double? estimatedWeight;

  /// Pickup location type.
  final PickupLocationType packageLocation;

  /// Special instructions.
  final String? specialInstructions;

  /// Creates a [CarrierPickupResponse].
  CarrierPickupResponse({
    this.confirmationNumber,
    this.pickupDate,
    this.status,
    this.pickupAddress,
    List<PickupPackage> packages = const [],
    this.estimatedWeight,
    this.packageLocation = PickupLocationType.unknown,
    this.specialInstructions,
  }) : packages = List<PickupPackage>.unmodifiable(packages);

  /// Parses a [CarrierPickupResponse] from a JSON map.
  factory CarrierPickupResponse.fromJson(Map<String, dynamic> json) {
    final nested = asJsonMap(json['carrierPickupRequest']) ?? json;
    final addrMap = asJsonMap(nested['pickupAddress']);
    return CarrierPickupResponse(
      confirmationNumber: json['confirmationNumber']?.toString(),
      pickupDate:
          json['pickupDate']?.toString() ?? nested['pickupDate']?.toString(),
      status: json['status']?.toString(),
      pickupAddress: addrMap == null ? null : PickupAddress.fromJson(addrMap),
      packages: asJsonList(
        nested['packages'],
      )
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(PickupPackage.fromJson)
          .toList(),
      estimatedWeight: asDouble(nested['estimatedWeight']),
      packageLocation: PickupLocationType.fromValue(
        nested['packageLocation']?.toString(),
      ),
      specialInstructions: nested['specialInstructions']?.toString(),
    );
  }
}
