import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../prices/prices_enums.dart';
import '../prices/prices_models.dart';

/// Payment account reference for a [ShippingPricingOption].
final class ShippingPaymentAccount {
  /// Account type (`EPS`, `PERMIT`, `METER`).
  final AccountType accountType;

  /// Account number.
  final String accountNumber;

  /// Creates a [ShippingPaymentAccount].
  const ShippingPaymentAccount({
    required this.accountType,
    required this.accountNumber,
  });

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'accountType': accountType.value,
        'accountNumber': accountNumber,
      };
}

/// Pricing tier option requested in `POST /shipments/v3/options/search`.
final class ShippingPricingOption {
  /// Requested pricing tier (e.g. [PriceType.commercial], [PriceType.retail]).
  final PriceType priceType;

  /// Optional payment account for commercial/contract rates.
  final ShippingPaymentAccount? paymentAccount;

  /// Creates a [ShippingPricingOption].
  const ShippingPricingOption({required this.priceType, this.paymentAccount});

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'priceType': priceType.value,
        'paymentAccount': paymentAccount?.toJson(),
      });
}

/// Package dimensions and attributes for `POST /shipments/v3/options/search`.
final class ShippingPackageDescription {
  /// Package weight in pounds.
  final double weight;

  /// Package length in inches.
  final double length;

  /// Package height in inches.
  final double height;

  /// Package width in inches.
  final double width;

  /// Optional girth in inches.
  final double? girth;

  /// Optional mail class filter.
  final MailClass? mailClass;

  /// Optional extra service codes.
  final List<int>? extraServices;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Declared package value in USD.
  final double? packageValue;

  /// Creates a [ShippingPackageDescription].
  const ShippingPackageDescription({
    required this.weight,
    required this.length,
    required this.height,
    required this.width,
    this.girth,
    this.mailClass,
    this.extraServices,
    this.mailingDate,
    this.packageValue,
  });

  /// Validates positive weight.
  void validate() {
    if (weight <= 0) {
      throw const UspsValidationException(
        'packageDescription.weight must be greater than 0.',
        field: 'packageDescription.weight',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'weight': weight,
        'length': length,
        'height': height,
        'width': width,
        'girth': girth,
        'mailClass': mailClass?.value,
        'extraServices': extraServices,
        'mailingDate': mailingDate,
        'packageValue': packageValue,
      });
}

/// Request body for `POST /shipments/v3/options/search`.
final class ShippingOptionsRequest {
  /// Pricing tiers to evaluate.
  final List<ShippingPricingOption> pricingOptions;

  /// Origin ZIP code (5-digit or ZIP+4).
  final String originZipCode;

  /// Destination ZIP code (5-digit or ZIP+4).
  final String destinationZipCode;

  /// Destination entry facility type.
  final DestinationEntryFacilityType? destinationEntryFacilityType;

  /// Package weight and dimensions.
  final ShippingPackageDescription packageDescription;

  /// Optional sort/filter mode (e.g. `PRICE`, `SERVICE_STANDARDS`).
  final String? shippingFilter;

  /// Creates a [ShippingOptionsRequest].
  const ShippingOptionsRequest({
    required this.pricingOptions,
    required this.originZipCode,
    required this.destinationZipCode,
    this.destinationEntryFacilityType,
    required this.packageDescription,
    this.shippingFilter,
  });

  /// Validates required fields before sending.
  void validate() {
    if (pricingOptions.isEmpty) {
      throw const UspsValidationException(
        'pricingOptions must not be empty.',
        field: 'pricingOptions',
      );
    }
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
    packageDescription.validate();
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'pricingOptions':
            pricingOptions.map((p) => p.toJson()).toList(growable: false),
        'originZIPCode': originZipCode,
        'destinationZIPCode': destinationZipCode,
        'destinationEntryFacilityType': destinationEntryFacilityType?.value,
        'packageDescription': packageDescription.toJson(),
        'shippingFilter': shippingFilter,
      });
}

/// Delivery commitment window inside a [ShippingRateOption].
final class DeliveryCommitment {
  /// Commitment label (e.g. `3 Days`).
  final String? name;

  /// Scheduled delivery date (`YYYY-MM-DD`).
  final String? scheduleDeliveryDate;

  /// Creates a [DeliveryCommitment].
  const DeliveryCommitment({this.name, this.scheduleDeliveryDate});

  /// Parses a [DeliveryCommitment] from a JSON map.
  factory DeliveryCommitment.fromJson(Map<String, dynamic> json) =>
      DeliveryCommitment(
        name: json['name']?.toString(),
        scheduleDeliveryDate: json['scheduleDeliveryDate']?.toString(),
      );
}

/// Rate variation inside a [ShippingMailOption].
final class ShippingRateOption {
  /// Delivery commitment window, if provided.
  final DeliveryCommitment? commitment;

  /// Total price including extra services.
  final double? totalPrice;

  /// Total base postage before extra services.
  final double? totalBasePrice;

  /// Line-item rate details.
  final List<RateDetail> rates;

  /// Creates a [ShippingRateOption].
  ShippingRateOption({
    this.commitment,
    this.totalPrice,
    this.totalBasePrice,
    List<RateDetail> rates = const [],
  }) : rates = List<RateDetail>.unmodifiable(rates);

  /// Parses a [ShippingRateOption] from a JSON map.
  factory ShippingRateOption.fromJson(Map<String, dynamic> json) {
    final commitMap = asJsonMap(json['commitment']);
    return ShippingRateOption(
      commitment:
          commitMap == null ? null : DeliveryCommitment.fromJson(commitMap),
      totalPrice: asDouble(json['totalPrice']),
      totalBasePrice: asDouble(json['totalBasePrice']),
      rates: asJsonList(
        json['rates'],
      )
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(RateDetail.fromJson)
          .toList(),
    );
  }
}

/// Mail class grouping inside a [ShippingPricingResult].
final class ShippingMailOption {
  /// Mail class.
  final MailClass mailClass;

  /// Raw mail class string.
  final String? rawMailClass;

  /// Available rate variations for this mail class.
  final List<ShippingRateOption> rateOptions;

  /// Creates a [ShippingMailOption].
  ShippingMailOption({
    this.mailClass = MailClass.unknown,
    this.rawMailClass,
    List<ShippingRateOption> rateOptions = const [],
  }) : rateOptions = List<ShippingRateOption>.unmodifiable(rateOptions);

  /// Parses a [ShippingMailOption] from a JSON map.
  factory ShippingMailOption.fromJson(Map<String, dynamic> json) {
    final rawMail = json['mailClass']?.toString();
    return ShippingMailOption(
      mailClass: MailClass.fromValue(rawMail),
      rawMailClass: rawMail,
      rateOptions: asJsonList(json['rateOptions'])
          .map(asJsonMap)
          .whereType<Map<String, dynamic>>()
          .map(ShippingRateOption.fromJson)
          .toList(),
    );
  }
}

/// Pricing tier result inside a [ShippingOptionsResponse].
final class ShippingPricingResult {
  /// Pricing tier.
  final PriceType priceType;

  /// Available shipping options under this pricing tier.
  final List<ShippingMailOption> shippingOptions;

  /// Creates a [ShippingPricingResult].
  ShippingPricingResult({
    this.priceType = PriceType.unknown,
    List<ShippingMailOption> shippingOptions = const [],
  }) : shippingOptions = List<ShippingMailOption>.unmodifiable(shippingOptions);

  /// Parses a [ShippingPricingResult] from a JSON map.
  factory ShippingPricingResult.fromJson(Map<String, dynamic> json) =>
      ShippingPricingResult(
        priceType: PriceType.fromValue(json['priceType']?.toString()),
        shippingOptions: asJsonList(json['shippingOptions'])
            .map(asJsonMap)
            .whereType<Map<String, dynamic>>()
            .map(ShippingMailOption.fromJson)
            .toList(),
      );
}

/// Response from `POST /shipments/v3/options/search`.
final class ShippingOptionsResponse {
  /// Echoed origin ZIP code.
  final String? originZipCode;

  /// Echoed destination ZIP code.
  final String? destinationZipCode;

  /// Results grouped by requested pricing tier.
  final List<ShippingPricingResult> pricingOptions;

  /// Creates a [ShippingOptionsResponse].
  ShippingOptionsResponse({
    this.originZipCode,
    this.destinationZipCode,
    List<ShippingPricingResult> pricingOptions = const [],
  }) : pricingOptions = List<ShippingPricingResult>.unmodifiable(
          pricingOptions,
        );

  /// Parses a [ShippingOptionsResponse] from a JSON map.
  factory ShippingOptionsResponse.fromJson(Map<String, dynamic> json) =>
      ShippingOptionsResponse(
        originZipCode: json['originZIPCode']?.toString(),
        destinationZipCode: json['destinationZIPCode']?.toString(),
        pricingOptions: asJsonList(json['pricingOptions'])
            .map(asJsonMap)
            .whereType<Map<String, dynamic>>()
            .map(ShippingPricingResult.fromJson)
            .toList(),
      );
}
