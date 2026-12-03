/// USPS v3 mail class identifiers for domestic and international pricing.
enum MailClass {
  /// USPS Ground Advantage.
  uspsGroundAdvantage('USPS_GROUND_ADVANTAGE'),

  /// Priority Mail.
  priorityMail('PRIORITY_MAIL'),

  /// Priority Mail Express.
  priorityMailExpress('PRIORITY_MAIL_EXPRESS'),

  /// Parcel Select.
  parcelSelect('PARCEL_SELECT'),

  /// Media Mail.
  mediaMail('MEDIA_MAIL'),

  /// Library Mail.
  libraryMail('LIBRARY_MAIL'),

  /// Bound Printed Matter.
  boundPrintedMatter('BOUND_PRINTED_MATTER'),

  /// First-Class Mail Letters.
  firstClassMailLetters('FIRST-CLASS_MAIL_LETTERS'),

  /// Priority Mail International.
  priorityMailInternational('PRIORITY_MAIL_INTERNATIONAL'),

  /// Priority Mail Express International.
  priorityMailExpressInternational('PRIORITY_MAIL_EXPRESS_INTERNATIONAL'),

  /// First-Class Package International Service.
  firstClassPackageInternationalService(
    'FIRST-CLASS_PACKAGE_INTERNATIONAL_SERVICE',
  ),

  /// Global Express Guaranteed.
  globalExpressGuaranteed('GLOBAL_EXPRESS_GUARANTEED'),

  /// First-Class Mail International.
  firstClassMailInternational('FIRST-CLASS_MAIL_INTERNATIONAL'),

  /// Unrecognized mail class returned by the API.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const MailClass(this.value);

  /// Parses a [MailClass] from a raw USPS string value.
  factory MailClass.fromValue(String? raw) {
    if (raw == null) return MailClass.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return MailClass.unknown;
  }
}

/// USPS mailpiece processing category.
enum ProcessingCategory {
  /// Machinable parcel or letter.
  machinable('MACHINABLE'),

  /// Non-machinable parcel or letter.
  nonMachinable('NON_MACHINABLE'),

  /// Letter-sized mailpiece.
  letters('LETTERS'),

  /// Flat-sized mailpiece.
  flats('FLATS'),

  /// Irregular parcel.
  irregular('IRREGULAR'),

  /// Nonstandard parcel.
  nonstandard('NONSTANDARD'),

  /// Unrecognized processing category.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const ProcessingCategory(this.value);

  /// Parses a [ProcessingCategory] from a raw USPS string value.
  factory ProcessingCategory.fromValue(String? raw) {
    if (raw == null) return ProcessingCategory.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return ProcessingCategory.unknown;
  }
}

/// USPS pricing tier.
enum PriceType {
  /// Retail counter pricing.
  retail('RETAIL'),

  /// Commercial base/plus pricing.
  commercial('COMMERCIAL'),

  /// Negotiated contract pricing.
  contract('CONTRACT'),

  /// Negotiated Service Agreement pricing.
  nsa('NSA'),

  /// Unrecognized price type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const PriceType(this.value);

  /// Parses a [PriceType] from a raw USPS string value.
  factory PriceType.fromValue(String? raw) {
    if (raw == null) return PriceType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return PriceType.unknown;
  }
}

/// Destination entry facility type for drop-shipment rate calculations.
enum DestinationEntryFacilityType {
  /// No destination entry discount.
  none('NONE'),

  /// Destination Delivery Unit (DDU).
  destinationDeliveryUnit('DESTINATION_DELIVERY_UNIT'),

  /// Destination Sectional Center Facility (DSCF).
  destinationSectionalCenterFacility('DESTINATION_SECTIONAL_CENTER_FACILITY'),

  /// Destination Network Distribution Center (DNDC).
  destinationNetworkDistributionCenter(
    'DESTINATION_NETWORK_DISTRIBUTION_CENTER',
  ),

  /// Destination Service Hub.
  destinationServiceHub('DESTINATION_SERVICE_HUB'),

  /// Unrecognized facility type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const DestinationEntryFacilityType(this.value);

  /// Parses a [DestinationEntryFacilityType] from a raw USPS string value.
  factory DestinationEntryFacilityType.fromValue(String? raw) {
    if (raw == null) return DestinationEntryFacilityType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return DestinationEntryFacilityType.unknown;
  }
}

/// USPS payment account type used for commercial/contract rate lookups.
enum AccountType {
  /// Enterprise Payment System (EPS).
  eps('EPS'),

  /// Permit Imprint.
  permit('PERMIT'),

  /// Postage Meter.
  meter('METER'),

  /// Unrecognized account type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const AccountType(this.value);

  /// Parses an [AccountType] from a raw USPS string value.
  factory AccountType.fromValue(String? raw) {
    if (raw == null) return AccountType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return AccountType.unknown;
  }
}
