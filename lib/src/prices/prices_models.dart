import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import 'prices_enums.dart';

/// Additional surcharge or fee applied to a USPS rate.
final class RateFee {
  /// Human-readable fee name.
  final String? name;

  /// USPS fee SKU code.
  final String? sku;

  /// Fee amount in USD.
  final double? price;

  /// Creates a [RateFee].
  const RateFee({this.name, this.sku, this.price});

  /// Parses a [RateFee] from a JSON map.
  factory RateFee.fromJson(Map<String, dynamic> json) => RateFee(
        name: json['name']?.toString(),
        sku: json['SKU']?.toString(),
        price: asDouble(json['price']),
      );
}

/// Individual rate component returned by USPS Prices v3 endpoints.
final class RateDetail {
  /// USPS product SKU.
  final String? sku;

  /// Human-readable product description.
  final String? description;

  /// Parsed [MailClass] enum value.
  final MailClass mailClass;

  /// Raw mail class string returned by USPS.
  final String? rawMailClass;

  /// Parsed [PriceType] enum value.
  final PriceType priceType;

  /// Rate price in USD.
  final double? price;

  /// Weight used for rating.
  final double? weight;

  /// Dimensional weight, if applicable.
  final double? dimWeight;

  /// Postal zone code.
  final String? zone;

  /// Additional fees/surcharges attached to this rate.
  final List<RateFee> fees;

  /// Effective start date string (`YYYY-MM-DD`), if returned.
  final String? startDate;

  /// Effective end date string (`YYYY-MM-DD`), if returned.
  final String? endDate;

  /// Creates a [RateDetail].
  RateDetail({
    this.sku,
    this.description,
    this.mailClass = MailClass.unknown,
    this.rawMailClass,
    this.priceType = PriceType.unknown,
    this.price,
    this.weight,
    this.dimWeight,
    this.zone,
    List<RateFee> fees = const [],
    this.startDate,
    this.endDate,
  }) : fees = List<RateFee>.unmodifiable(fees);

  /// Parses a [RateDetail] from a JSON map.
  factory RateDetail.fromJson(Map<String, dynamic> json) {
    final rawMailClass = json['mailClass']?.toString();
    return RateDetail(
      sku: json['SKU']?.toString(),
      description: json['description']?.toString(),
      mailClass: MailClass.fromValue(rawMailClass),
      rawMailClass: rawMailClass,
      priceType: PriceType.fromValue(json['priceType']?.toString()),
      price: asDouble(json['price']),
      weight: asDouble(json['weight']),
      dimWeight: asDouble(json['dimWeight']),
      zone: json['zone']?.toString(),
      fees: asJsonList(
        json['fees'],
      )
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(RateFee.fromJson)
          .toList(),
      startDate: json['startDate']?.toString(),
      endDate: json['endDate']?.toString(),
    );
  }
}

/// A rate option bundle returned by `total-rates/search` or
/// `base-rates-list/search`.
final class RateOption {
  /// Total base postage before extra services.
  final double? totalBasePrice;

  /// Total price including extra services and fees.
  final double? totalPrice;

  /// Individual rate entries in this option.
  final List<RateDetail> rates;

  /// Extra service details included in this option, if any.
  final List<Map<String, dynamic>> extraServices;

  /// Creates a [RateOption].
  RateOption({
    this.totalBasePrice,
    this.totalPrice,
    List<RateDetail> rates = const [],
    List<Map<String, dynamic>> extraServices = const [],
  })  : rates = List<RateDetail>.unmodifiable(rates),
        extraServices = List<Map<String, dynamic>>.unmodifiable(extraServices);

  /// Parses a [RateOption] from a JSON map.
  factory RateOption.fromJson(Map<String, dynamic> json) => RateOption(
        totalBasePrice: asDouble(json['totalBasePrice']),
        totalPrice: asDouble(json['totalPrice']),
        rates: asJsonList(
          json['rates'],
        )
            .map(asJsonMap)
            .whereType<Map<String, dynamic>>()
            .map(RateDetail.fromJson)
            .toList(),
        extraServices: asJsonList(
          json['extraServices'],
        ).map(asJsonMap).whereType<Map<String, dynamic>>().toList(),
      );
}

/// Unified response wrapper for USPS Prices v3 search endpoints.
final class RatesSearchResponse {
  /// Aggregate rate options (populated by `total-rates/search` and
  /// `base-rates-list/search`).
  final List<RateOption> rateOptions;

  /// Direct rate list (populated by `base-rates/search` and
  /// `letter-rates/search`).
  final List<RateDetail> rates;

  /// Top-level `totalBasePrice` when returned directly without `rateOptions`.
  final double? totalBasePrice;

  /// Top-level `price` when returned by `extra-service-rates/search`.
  final double? price;

  /// Top-level `SKU` when returned by `extra-service-rates/search`.
  final String? sku;

  /// Creates a [RatesSearchResponse].
  RatesSearchResponse({
    List<RateOption> rateOptions = const [],
    List<RateDetail> rates = const [],
    this.totalBasePrice,
    this.price,
    this.sku,
  })  : rateOptions = List<RateOption>.unmodifiable(rateOptions),
        rates = List<RateDetail>.unmodifiable(rates);

  /// Parses a [RatesSearchResponse] from a JSON map.
  factory RatesSearchResponse.fromJson(Map<String, dynamic> json) =>
      RatesSearchResponse(
        rateOptions: asJsonList(json['rateOptions'])
            .map(asJsonMap)
            .whereType<Map<String, dynamic>>()
            .map(RateOption.fromJson)
            .toList(),
        rates: asJsonList(json['rates'])
            .map(asJsonMap)
            .whereType<Map<String, dynamic>>()
            .map(RateDetail.fromJson)
            .toList(),
        totalBasePrice: asDouble(json['totalBasePrice']),
        price: asDouble(json['price']),
        sku: json['SKU']?.toString(),
      );
}

/// Non-machinable letter indicators used in `letter-rates/search`.
final class NonMachinableIndicators {
  /// Whether the letter is polybagged.
  final bool? isPolybagged;

  /// Whether the letter has closure devices.
  final bool? hasClosureDevices;

  /// Whether the letter contains loose items.
  final bool? hasLooseItems;

  /// Whether the letter is rigid.
  final bool? isRigid;

  /// Whether the letter is a self-mailer.
  final bool? isSelfMailer;

  /// Whether the letter is a booklet.
  final bool? isBooklet;

  /// Creates a [NonMachinableIndicators].
  const NonMachinableIndicators({
    this.isPolybagged,
    this.hasClosureDevices,
    this.hasLooseItems,
    this.isRigid,
    this.isSelfMailer,
    this.isBooklet,
  });

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'isPolybagged': isPolybagged,
        'hasClosureDevices': hasClosureDevices,
        'hasLooseItems': hasLooseItems,
        'isRigid': isRigid,
        'isSelfMailer': isSelfMailer,
        'isBooklet': isBooklet,
      });
}

/// Request body for `POST /prices/v3/base-rates/search`.
final class DomesticBaseRatesRequest {
  /// Origin 5-digit ZIP code.
  final String originZipCode;

  /// Destination 5-digit ZIP code.
  final String destinationZipCode;

  /// Package weight in pounds.
  final double weight;

  /// Package length in inches.
  final double length;

  /// Package width in inches.
  final double width;

  /// Package height in inches.
  final double height;

  /// Mail class to rate.
  final MailClass mailClass;

  /// Processing category (e.g. `MACHINABLE`).
  final ProcessingCategory processingCategory;

  /// Destination entry facility type.
  final DestinationEntryFacilityType destinationEntryFacilityType;

  /// USPS rate indicator (e.g. `DR`, `SP`).
  final String? rateIndicator;

  /// Pricing tier.
  final PriceType? priceType;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Creates a [DomesticBaseRatesRequest].
  const DomesticBaseRatesRequest({
    required this.originZipCode,
    required this.destinationZipCode,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
    required this.mailClass,
    this.processingCategory = ProcessingCategory.machinable,
    this.destinationEntryFacilityType = DestinationEntryFacilityType.none,
    this.rateIndicator,
    this.priceType,
    this.accountType,
    this.accountNumber,
    this.mailingDate,
  });

  /// Validates required dimensions and ZIP codes.
  void validate() {
    _requireNonEmpty(originZipCode, 'originZipCode');
    _requireNonEmpty(destinationZipCode, 'destinationZipCode');
    _requirePositive(weight, 'weight');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'destinationZIPCode': destinationZipCode,
        'weight': weight,
        'length': length,
        'width': width,
        'height': height,
        'mailClass': mailClass.value,
        'processingCategory': processingCategory.value,
        'destinationEntryFacilityType': destinationEntryFacilityType.value,
        'rateIndicator': rateIndicator,
        'priceType': priceType?.value,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
        'mailingDate': mailingDate,
      });
}

/// Request body for `POST /prices/v3/base-rates-list/search`.
final class DomesticBaseRatesListRequest {
  /// Origin 5-digit ZIP code.
  final String originZipCode;

  /// Destination 5-digit ZIP code.
  final String destinationZipCode;

  /// Package weight in pounds.
  final double weight;

  /// Package length in inches.
  final double length;

  /// Package width in inches.
  final double width;

  /// Package height in inches.
  final double height;

  /// Primary mail class, if filtering to one.
  final MailClass? mailClass;

  /// List of mail classes to evaluate.
  final List<MailClass>? mailClasses;

  /// Pricing tier.
  final PriceType? priceType;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Whether the package has nonstandard characteristics.
  final bool? hasNonstandardCharacteristics;

  /// Creates a [DomesticBaseRatesListRequest].
  const DomesticBaseRatesListRequest({
    required this.originZipCode,
    required this.destinationZipCode,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
    this.mailClass,
    this.mailClasses,
    this.priceType,
    this.mailingDate,
    this.accountType,
    this.accountNumber,
    this.hasNonstandardCharacteristics,
  });

  /// Validates required fields.
  void validate() {
    _requireNonEmpty(originZipCode, 'originZipCode');
    _requireNonEmpty(destinationZipCode, 'destinationZipCode');
    _requirePositive(weight, 'weight');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'destinationZIPCode': destinationZipCode,
        'weight': weight,
        'length': length,
        'width': width,
        'height': height,
        'mailClass': mailClass?.value,
        'mailClasses': mailClasses?.map((m) => m.value).toList(),
        'priceType': priceType?.value,
        'mailingDate': mailingDate,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
        'hasNonstandardCharacteristics': hasNonstandardCharacteristics,
      });
}

/// Request body for `POST /prices/v3/total-rates/search`.
final class DomesticTotalRatesRequest {
  /// Origin 5-digit ZIP code.
  final String originZipCode;

  /// Destination 5-digit ZIP code.
  final String destinationZipCode;

  /// Package weight in pounds.
  final double weight;

  /// Package length in inches.
  final double length;

  /// Package width in inches.
  final double width;

  /// Package height in inches.
  final double height;

  /// Optional mail class filter.
  final MailClass? mailClass;

  /// Pricing tier.
  final PriceType? priceType;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Declared item value in USD.
  final double? itemValue;

  /// Extra service codes (e.g. `[415]`).
  final List<int>? extraServices;

  /// Creates a [DomesticTotalRatesRequest].
  const DomesticTotalRatesRequest({
    required this.originZipCode,
    required this.destinationZipCode,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
    this.mailClass,
    this.priceType,
    this.mailingDate,
    this.accountType,
    this.accountNumber,
    this.itemValue,
    this.extraServices,
  });

  /// Validates required fields.
  void validate() {
    _requireNonEmpty(originZipCode, 'originZipCode');
    _requireNonEmpty(destinationZipCode, 'destinationZipCode');
    _requirePositive(weight, 'weight');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'destinationZIPCode': destinationZipCode,
        'weight': weight,
        'length': length,
        'width': width,
        'height': height,
        'mailClass': mailClass?.value,
        'priceType': priceType?.value,
        'mailingDate': mailingDate,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
        'itemValue': itemValue,
        'extraServices': extraServices,
      });
}

/// Request body for `POST /prices/v3/extra-service-rates/search`.
final class DomesticExtraServiceRatesRequest {
  /// Numeric USPS extra service code.
  final int extraService;

  /// Mail class.
  final MailClass mailClass;

  /// Pricing tier.
  final PriceType priceType;

  /// Declared item value in USD.
  final double? itemValue;

  /// Package weight in pounds.
  final double? weight;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Creates a [DomesticExtraServiceRatesRequest].
  const DomesticExtraServiceRatesRequest({
    required this.extraService,
    required this.mailClass,
    required this.priceType,
    this.itemValue,
    this.weight,
    this.mailingDate,
    this.accountType,
    this.accountNumber,
  });

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'extraService': extraService,
        'mailClass': mailClass.value,
        'priceType': priceType.value,
        'itemValue': itemValue,
        'weight': weight,
        'mailingDate': mailingDate,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
      });
}

/// Request body for `POST /prices/v3/letter-rates/search`.
final class DomesticLetterRatesRequest {
  /// Weight in ounces.
  final double weight;

  /// Length in inches.
  final double length;

  /// Height in inches.
  final double height;

  /// Thickness in inches.
  final double thickness;

  /// Processing category (typically [ProcessingCategory.letters]).
  final ProcessingCategory processingCategory;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Non-machinable indicators.
  final NonMachinableIndicators? nonMachinableIndicators;

  /// Creates a [DomesticLetterRatesRequest].
  const DomesticLetterRatesRequest({
    required this.weight,
    required this.length,
    required this.height,
    required this.thickness,
    this.processingCategory = ProcessingCategory.letters,
    this.mailingDate,
    this.nonMachinableIndicators,
  });

  /// Validates required fields.
  void validate() => _requirePositive(weight, 'weight');

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'weight': weight,
        'length': length,
        'height': height,
        'thickness': thickness,
        'processingCategory': processingCategory.value,
        'mailingDate': mailingDate,
        'nonMachinableIndicators': nonMachinableIndicators?.toJson(),
      });
}

/// Request body for `POST /international-prices/v3/base-rates/search`.
final class InternationalBaseRatesRequest {
  /// Origin 5-digit US ZIP code.
  final String originZipCode;

  /// Foreign destination postal code.
  final String? foreignPostalCode;

  /// ISO 3166-1 alpha-2 destination country code.
  final String destinationCountryCode;

  /// Destination entry facility type.
  final DestinationEntryFacilityType destinationEntryFacilityType;

  /// Weight in pounds.
  final double weight;

  /// Length in inches.
  final double length;

  /// Width in inches.
  final double width;

  /// Height in inches.
  final double height;

  /// International mail class.
  final MailClass mailClass;

  /// Processing category.
  final ProcessingCategory processingCategory;

  /// USPS rate indicator.
  final String? rateIndicator;

  /// Pricing tier.
  final PriceType? priceType;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Creates an [InternationalBaseRatesRequest].
  const InternationalBaseRatesRequest({
    required this.originZipCode,
    this.foreignPostalCode,
    required this.destinationCountryCode,
    this.destinationEntryFacilityType = DestinationEntryFacilityType.none,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
    required this.mailClass,
    this.processingCategory = ProcessingCategory.nonMachinable,
    this.rateIndicator,
    this.priceType,
    this.accountType,
    this.accountNumber,
    this.mailingDate,
  });

  /// Validates required fields.
  void validate() {
    _requireNonEmpty(originZipCode, 'originZipCode');
    _requireNonEmpty(destinationCountryCode, 'destinationCountryCode');
    _requirePositive(weight, 'weight');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'foreignPostalCode': foreignPostalCode,
        'destinationCountryCode': destinationCountryCode,
        'destinationEntryFacilityType': destinationEntryFacilityType.value,
        'weight': weight,
        'length': length,
        'width': width,
        'height': height,
        'mailClass': mailClass.value,
        'processingCategory': processingCategory.value,
        'rateIndicator': rateIndicator,
        'priceType': priceType?.value,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
        'mailingDate': mailingDate,
      });
}

/// Request body for `POST /international-prices/v3/base-rates-list/search`.
final class InternationalBaseRatesListRequest {
  /// Origin 5-digit US ZIP code.
  final String originZipCode;

  /// Foreign destination postal code.
  final String? foreignPostalCode;

  /// ISO 3166-1 alpha-2 destination country code.
  final String destinationCountryCode;

  /// Weight in pounds.
  final double weight;

  /// Length in inches.
  final double length;

  /// Width in inches.
  final double width;

  /// Height in inches.
  final double height;

  /// Optional mail class filter.
  final MailClass? mailClass;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Creates an [InternationalBaseRatesListRequest].
  const InternationalBaseRatesListRequest({
    required this.originZipCode,
    this.foreignPostalCode,
    required this.destinationCountryCode,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
    this.mailClass,
    this.mailingDate,
    this.accountType,
    this.accountNumber,
  });

  /// Validates required fields.
  void validate() {
    _requireNonEmpty(originZipCode, 'originZipCode');
    _requireNonEmpty(destinationCountryCode, 'destinationCountryCode');
    _requirePositive(weight, 'weight');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'foreignPostalCode': foreignPostalCode,
        'destinationCountryCode': destinationCountryCode,
        'weight': weight,
        'length': length,
        'width': width,
        'height': height,
        'mailClass': mailClass?.value,
        'mailingDate': mailingDate,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
      });
}

/// Request body for `POST /international-prices/v3/total-rates/search`.
final class InternationalTotalRatesRequest {
  /// Origin 5-digit US ZIP code.
  final String originZipCode;

  /// Foreign destination postal code.
  final String? foreignPostalCode;

  /// ISO 3166-1 alpha-2 destination country code.
  final String destinationCountryCode;

  /// Weight in pounds.
  final double weight;

  /// Length in inches.
  final double length;

  /// Width in inches.
  final double width;

  /// Height in inches.
  final double height;

  /// International mail class.
  final MailClass? mailClass;

  /// Pricing tier.
  final PriceType? priceType;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Declared item value in USD.
  final double? itemValue;

  /// Extra service codes.
  final List<int>? extraServices;

  /// Creates an [InternationalTotalRatesRequest].
  const InternationalTotalRatesRequest({
    required this.originZipCode,
    this.foreignPostalCode,
    required this.destinationCountryCode,
    required this.weight,
    required this.length,
    required this.width,
    required this.height,
    this.mailClass,
    this.priceType,
    this.mailingDate,
    this.accountType,
    this.accountNumber,
    this.itemValue,
    this.extraServices,
  });

  /// Validates required fields.
  void validate() {
    _requireNonEmpty(originZipCode, 'originZipCode');
    _requireNonEmpty(destinationCountryCode, 'destinationCountryCode');
    _requirePositive(weight, 'weight');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'originZIPCode': originZipCode,
        'foreignPostalCode': foreignPostalCode,
        'destinationCountryCode': destinationCountryCode,
        'weight': weight,
        'length': length,
        'width': width,
        'height': height,
        'mailClass': mailClass?.value,
        'priceType': priceType?.value,
        'mailingDate': mailingDate,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
        'itemValue': itemValue,
        'extraServices': extraServices,
      });
}

/// Request body for `POST /international-prices/v3/extra-service-rates/search`.
final class InternationalExtraServiceRatesRequest {
  /// Numeric extra service code.
  final int extraService;

  /// International mail class.
  final MailClass mailClass;

  /// Pricing tier.
  final PriceType priceType;

  /// ISO 3166-1 alpha-2 destination country code.
  final String destinationCountryCode;

  /// Declared item value in USD.
  final double? itemValue;

  /// Package weight in pounds.
  final double? weight;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// USPS rate indicator.
  final String? rateIndicator;

  /// Commercial account type.
  final AccountType? accountType;

  /// Commercial account number.
  final String? accountNumber;

  /// Creates an [InternationalExtraServiceRatesRequest].
  const InternationalExtraServiceRatesRequest({
    required this.extraService,
    required this.mailClass,
    required this.priceType,
    required this.destinationCountryCode,
    this.itemValue,
    this.weight,
    this.mailingDate,
    this.rateIndicator,
    this.accountType,
    this.accountNumber,
  });

  /// Validates required fields.
  void validate() =>
      _requireNonEmpty(destinationCountryCode, 'destinationCountryCode');

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'extraService': extraService,
        'mailClass': mailClass.value,
        'priceType': priceType.value,
        'destinationCountryCode': destinationCountryCode,
        'itemValue': itemValue,
        'weight': weight,
        'mailingDate': mailingDate,
        'rateIndicator': rateIndicator,
        'accountType': accountType?.value,
        'accountNumber': accountNumber,
      });
}

/// Request body for `POST /international-prices/v3/letter-rates/search`.
final class InternationalLetterRatesRequest {
  /// Weight in ounces.
  final double weight;

  /// Length in inches.
  final double length;

  /// Height in inches.
  final double height;

  /// Thickness in inches.
  final double thickness;

  /// ISO 3166-1 alpha-2 destination country code.
  final String destinationCountryCode;

  /// Processing category.
  final ProcessingCategory processingCategory;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Non-machinable indicators.
  final NonMachinableIndicators? nonMachinableIndicators;

  /// Extra service codes.
  final List<int>? extraServices;

  /// Declared item value in USD.
  final double? itemValue;

  /// Creates an [InternationalLetterRatesRequest].
  const InternationalLetterRatesRequest({
    required this.weight,
    required this.length,
    required this.height,
    required this.thickness,
    required this.destinationCountryCode,
    this.processingCategory = ProcessingCategory.letters,
    this.mailingDate,
    this.nonMachinableIndicators,
    this.extraServices,
    this.itemValue,
  });

  /// Validates required fields.
  void validate() {
    _requirePositive(weight, 'weight');
    _requireNonEmpty(destinationCountryCode, 'destinationCountryCode');
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'weight': weight,
        'length': length,
        'height': height,
        'thickness': thickness,
        'destinationCountryCode': destinationCountryCode,
        'processingCategory': processingCategory.value,
        'mailingDate': mailingDate,
        'nonMachinableIndicators': nonMachinableIndicators?.toJson(),
        'extraServices': extraServices,
        'itemValue': itemValue,
      });
}

void _requireNonEmpty(String value, String field) {
  if (value.trim().isEmpty) {
    throw UspsValidationException('$field is required.', field: field);
  }
}

void _requirePositive(double value, String field) {
  if (value <= 0) {
    throw UspsValidationException(
      '$field must be greater than 0.',
      field: field,
    );
  }
}
