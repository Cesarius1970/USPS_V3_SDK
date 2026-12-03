import 'dart:convert';
import 'dart:typed_data';

import '../core/json_helpers.dart';
import '../core/multipart_parser.dart';
import '../core/usps_exception.dart';
import '../core/usps_http_transport.dart';
import '../prices/prices_enums.dart';

/// Output image format for USPS shipping labels.
enum LabelImageType {
  /// PDF document.
  pdf('PDF'),

  /// TIFF raster image.
  tiff('TIFF'),

  /// ZPL thermal printer format (203 DPI).
  zpl203dpi('ZPL203DPI'),

  /// ZPL thermal printer format (300 DPI).
  zpl300dpi('ZPL300DPI'),

  /// SVG vector image.
  svg('SVG'),

  /// PNG raster image.
  png('PNG'),

  /// No label image returned (metadata only).
  none('NONE'),

  /// Unrecognized image type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const LabelImageType(this.value);

  /// Parses a [LabelImageType] from a raw USPS string.
  factory LabelImageType.fromValue(String? raw) {
    if (raw == null) return LabelImageType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return LabelImageType.unknown;
  }
}

/// Physical label stock dimensions.
enum LabelType {
  /// 4x6 inch shipping label.
  label4x6('4X6LABEL'),

  /// 4x5 inch shipping label.
  label4x5('4X5LABEL'),

  /// 3x5 inch shipping label.
  label3x5('3X5LABEL'),

  /// 6x4 inch shipping label.
  label6x4('6X4LABEL'),

  /// 2x1.5 inch indicia label.
  label2x15('2X1.5LABEL'),

  /// Unrecognized label type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const LabelType(this.value);

  /// Parses a [LabelType] from a raw USPS string.
  factory LabelType.fromValue(String? raw) {
    if (raw == null) return LabelType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return LabelType.unknown;
  }
}

/// Image rendering options for USPS label generation and reprints.
final class LabelImageInfo {
  /// Desired label image format.
  final LabelImageType imageType;

  /// Label dimensions.
  final LabelType? labelType;

  /// Receipt rendering option (e.g. `NONE`, `SEPARATE_PAGE`, `SAME_PAGE`).
  final String? receiptOption;

  /// Whether to suppress postage amount on the label.
  final bool? suppressPostage;

  /// Whether to suppress the mailing date on the label.
  final bool? suppressMailDate;

  /// Whether this is a return label.
  final bool? returnLabel;

  /// Whether to hold the label for a manifest.
  final bool? holdForManifest;

  /// Package sequence number in a multi-piece shipment.
  final int? packageNumber;

  /// Total package count in a multi-piece shipment.
  final int? totalPackages;

  /// Branding image layout format (e.g. `ONE_SQUARE`).
  final String? brandingImageFormat;

  /// UUIDs of uploaded branding images to apply.
  final List<String>? brandingImageUuids;

  /// Creates a [LabelImageInfo].
  const LabelImageInfo({
    this.imageType = LabelImageType.pdf,
    this.labelType,
    this.receiptOption,
    this.suppressPostage,
    this.suppressMailDate,
    this.returnLabel,
    this.holdForManifest,
    this.packageNumber,
    this.totalPackages,
    this.brandingImageFormat,
    this.brandingImageUuids,
  });

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'imageType': imageType.value,
        'labelType': labelType?.value,
        'receiptOption': receiptOption,
        'suppressPostage': suppressPostage,
        'suppressMailDate': suppressMailDate,
        'returnLabel': returnLabel,
        'holdForManifest': holdForManifest,
        'packageNumber': packageNumber,
        'totalPackages': totalPackages,
        'brandingImageFormat': brandingImageFormat,
        'brandingImageUUIDs': brandingImageUuids,
      });
}

/// Recipient or sender address for domestic and international labels.
final class LabelAddress {
  /// First name.
  final String? firstName;

  /// Last name.
  final String? lastName;

  /// Firm or company name.
  final String? firm;

  /// Phone number.
  final String? phone;

  /// Email address.
  final String? email;

  /// Primary street address.
  final String streetAddress;

  /// Secondary address (apt/suite).
  final String? secondaryAddress;

  /// City name.
  final String city;

  /// Two-letter US state code (domestic).
  final String? state;

  /// Five-digit US ZIP code (domestic).
  final String? zipCode;

  /// Four-digit US ZIP+4 add-on.
  final String? zipPlus4;

  /// Puerto Rico urbanization.
  final String? urbanization;

  /// Foreign postal code (international).
  final String? postalCode;

  /// Foreign province/region (international).
  final String? province;

  /// Country name (international).
  final String? country;

  /// ISO 3166-1 alpha-2 country code (international, e.g. `FR`, `CA`).
  final String? countryIsoAlpha2Code;

  /// Creates a [LabelAddress].
  const LabelAddress({
    this.firstName,
    this.lastName,
    this.firm,
    this.phone,
    this.email,
    required this.streetAddress,
    this.secondaryAddress,
    required this.city,
    this.state,
    this.zipCode,
    this.zipPlus4,
    this.urbanization,
    this.postalCode,
    this.province,
    this.country,
    this.countryIsoAlpha2Code,
  });

  /// Validates required street and city fields.
  void validate(String prefix) {
    if (streetAddress.trim().isEmpty) {
      throw UspsValidationException(
        '$prefix.streetAddress is required.',
        field: '$prefix.streetAddress',
      );
    }
    if (city.trim().isEmpty) {
      throw UspsValidationException(
        '$prefix.city is required.',
        field: '$prefix.city',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'firstName': firstName,
        'lastName': lastName,
        'firm': firm,
        'phone': phone,
        'email': email,
        'streetAddress': streetAddress,
        'secondaryAddress': secondaryAddress,
        'city': city,
        'state': state,
        'ZIPCode': zipCode,
        'ZIPPlus4': zipPlus4,
        'urbanization': urbanization,
        'postalCode': postalCode,
        'province': province,
        'country': country,
        'countryISOAlpha2Code': countryIsoAlpha2Code,
      });
}

/// Package weight, dimensions, and mail class details for label creation.
final class PackageDescription {
  /// Mail class.
  final MailClass mailClass;

  /// Rate indicator (e.g. `SP`, `DR`).
  final String rateIndicator;

  /// Weight unit of measure (`lb` or `oz`).
  final String weightUom;

  /// Package weight.
  final double weight;

  /// Dimensions unit of measure (`in`).
  final String dimensionsUom;

  /// Length in inches.
  final double length;

  /// Width in inches.
  final double width;

  /// Height in inches.
  final double height;

  /// Optional girth in inches.
  final double? girth;

  /// Processing category.
  final ProcessingCategory processingCategory;

  /// Mailing date (`YYYY-MM-DD`).
  final String mailingDate;

  /// Extra service codes.
  final List<int>? extraServices;

  /// Destination entry facility type.
  final DestinationEntryFacilityType? destinationEntryFacilityType;

  /// Declared item value in USD.
  final double? itemValue;

  /// Customer reference entries.
  final List<Map<String, dynamic>>? customerReference;

  /// Creates a [PackageDescription].
  const PackageDescription({
    required this.mailClass,
    this.rateIndicator = 'SP',
    this.weightUom = 'lb',
    required this.weight,
    this.dimensionsUom = 'in',
    required this.length,
    required this.width,
    required this.height,
    this.girth,
    this.processingCategory = ProcessingCategory.machinable,
    required this.mailingDate,
    this.extraServices,
    this.destinationEntryFacilityType,
    this.itemValue,
    this.customerReference,
  });

  /// Validates weight and mailing date.
  void validate() {
    if (weight <= 0) {
      throw const UspsValidationException(
        'packageDescription.weight must be greater than 0.',
        field: 'packageDescription.weight',
      );
    }
    if (mailingDate.trim().isEmpty) {
      throw const UspsValidationException(
        'packageDescription.mailingDate is required.',
        field: 'packageDescription.mailingDate',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'mailClass': mailClass.value,
        'rateIndicator': rateIndicator,
        'weightUOM': weightUom,
        'weight': weight,
        'dimensionsUOM': dimensionsUom,
        'length': length,
        'width': width,
        'height': height,
        'girth': girth,
        'processingCategory': processingCategory.value,
        'mailingDate': mailingDate,
        'extraServices': extraServices,
        'destinationEntryFacilityType': destinationEntryFacilityType?.value,
        'itemValue': itemValue,
        'customerReference': customerReference,
      });
}

/// Line item inside a customs declaration form.
final class CustomsContentItem {
  /// Item description.
  final String itemDescription;

  /// Item quantity.
  final int quantity;

  /// Total item weight.
  final double itemWeight;

  /// Weight unit of measure (`lb` or `oz`).
  final String weightUom;

  /// Total item value in USD.
  final double itemValue;

  /// Six-to-ten digit HS tariff number.
  final String? hsTariffNumber;

  /// ISO 3166-1 alpha-2 country of origin.
  final String? countryOfOrigin;

  /// Creates a [CustomsContentItem].
  const CustomsContentItem({
    required this.itemDescription,
    required this.quantity,
    required this.itemWeight,
    this.weightUom = 'lb',
    required this.itemValue,
    this.hsTariffNumber,
    this.countryOfOrigin,
  });

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'itemDescription': itemDescription,
        'quantity': quantity,
        'itemWeight': itemWeight,
        'weightUOM': weightUom,
        'itemValue': itemValue,
        'HSTariffNumber': hsTariffNumber,
        'countryOfOrigin': countryOfOrigin,
      });
}

/// Customs declaration form for international shipments.
final class CustomsForm {
  /// Content category (e.g. `MERCHANDISE`, `GIFT`, `DOCUMENTS`).
  final String contentType;

  /// Explanation if `contentType` is `OTHER`.
  final String? contentComments;

  /// Restriction type (e.g. `NONE`).
  final String? restrictionType;

  /// Importer customs reference.
  final String? importersReference;

  /// Customs line items.
  final List<CustomsContentItem> contents;

  /// Creates a [CustomsForm].
  const CustomsForm({
    required this.contentType,
    this.contentComments,
    this.restrictionType,
    this.importersReference,
    required this.contents,
  });

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'contentType': contentType,
        'contentComments': contentComments,
        'restrictionType': restrictionType,
        'importersReference': importersReference,
        'contents': contents.map((c) => c.toJson()).toList(growable: false),
      });
}

/// Request body for `POST /labels/v3/label`.
final class DomesticLabelRequest {
  /// Label image rendering options.
  final LabelImageInfo imageInfo;

  /// Destination address.
  final LabelAddress toAddress;

  /// Origin/sender address.
  final LabelAddress fromAddress;

  /// Optional return address if different from [fromAddress].
  final LabelAddress? returnAddress;

  /// Package dimensions, weight, and mail class.
  final PackageDescription packageDescription;

  /// Optional customs form (e.g. for APO/FPO/DPO or territories).
  final CustomsForm? customsForm;

  /// Creates a [DomesticLabelRequest].
  const DomesticLabelRequest({
    this.imageInfo = const LabelImageInfo(),
    required this.toAddress,
    required this.fromAddress,
    this.returnAddress,
    required this.packageDescription,
    this.customsForm,
  });

  /// Validates required sub-objects before sending.
  void validate() {
    toAddress.validate('toAddress');
    fromAddress.validate('fromAddress');
    packageDescription.validate();
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'imageInfo': imageInfo.toJson(),
        'toAddress': toAddress.toJson(),
        'fromAddress': fromAddress.toJson(),
        'returnAddress': returnAddress?.toJson(),
        'packageDescription': packageDescription.toJson(),
        'customsForm': customsForm?.toJson(),
      });
}

/// Request body for `POST /international-labels/v3/international-label`.
final class InternationalLabelRequest {
  /// Label image rendering options.
  final LabelImageInfo imageInfo;

  /// Foreign destination address.
  final LabelAddress toAddress;

  /// Domestic sender address.
  final LabelAddress fromAddress;

  /// Package dimensions, weight, and international mail class.
  final PackageDescription packageDescription;

  /// Customs declaration form.
  final CustomsForm customsForm;

  /// Creates an [InternationalLabelRequest].
  const InternationalLabelRequest({
    this.imageInfo = const LabelImageInfo(),
    required this.toAddress,
    required this.fromAddress,
    required this.packageDescription,
    required this.customsForm,
  });

  /// Validates required sub-objects before sending.
  void validate() {
    toAddress.validate('toAddress');
    fromAddress.validate('fromAddress');
    packageDescription.validate();
    if (customsForm.contents.isEmpty) {
      throw const UspsValidationException(
        'customsForm.contents must not be empty.',
        field: 'customsForm.contents',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'imageInfo': imageInfo.toJson(),
        'toAddress': toAddress.toJson(),
        'fromAddress': fromAddress.toJson(),
        'packageDescription': packageDescription.toJson(),
        'customsForm': customsForm.toJson(),
      };
}

/// Request body for label reprint endpoints.
final class LabelReprintRequest {
  /// Rendering options for the reprinted label.
  final LabelImageInfo imageInfo;

  /// Creates a [LabelReprintRequest].
  const LabelReprintRequest({this.imageInfo = const LabelImageInfo()});

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'imageInfo': imageInfo.toJson(),
      };
}

/// JSON Patch operation (RFC 6902) for `PATCH /labels/v3/label/{trackingNumber}`.
final class JsonPatchOperation {
  /// Patch operation (`replace`, `add`, `remove`).
  final String op;

  /// JSON pointer path (e.g. `/packageDescription/weight`).
  final String path;

  /// New value for `replace` or `add`.
  final Object? value;

  /// Creates a [JsonPatchOperation].
  const JsonPatchOperation({required this.op, required this.path, this.value});

  /// Serializes to JSON.
  Map<String, dynamic> toJson() =>
      stripNulls(<String, dynamic>{'op': op, 'path': path, 'value': value});
}

/// Parsed response from USPS label creation, edit, or reprint endpoints.
final class LabelResponse {
  /// Assigned USPS tracking number.
  final String? trackingNumber;

  /// Postage charged in USD.
  final double? postage;

  /// Routing barcode or ZIP routing information.
  final String? routingInformation;

  /// Postal zone.
  final String? zone;

  /// Decoded binary label payload (PDF, PNG, TIFF, ZPL, etc.).
  final Uint8List? labelImageBytes;

  /// MIME content type of [labelImageBytes] (e.g. `application/pdf`).
  final String? labelContentType;

  /// Filename of the label part, if provided.
  final String? labelFileName;

  /// Decoded binary receipt payload, if a separate receipt part was returned.
  final Uint8List? receiptImageBytes;

  /// Full JSON metadata map returned alongside the label.
  final Map<String, dynamic> metadata;

  /// Creates a [LabelResponse].
  LabelResponse({
    this.trackingNumber,
    this.postage,
    this.routingInformation,
    this.zone,
    this.labelImageBytes,
    this.labelContentType,
    this.labelFileName,
    this.receiptImageBytes,
    Map<String, dynamic> metadata = const {},
  }) : metadata = Map<String, dynamic>.unmodifiable(metadata);

  /// Builds a [LabelResponse] from a [UspsRawResponse], supporting both
  /// `multipart/*` and `application/json` (with optional base64 `labelImage`)
  /// payloads.
  factory LabelResponse.fromHttpResponse(UspsRawResponse response) {
    final contentType = _findHeader(response.headers, 'content-type') ?? '';
    final isMultipart = contentType.toLowerCase().contains('multipart/') ||
        (response.bodyBytes.length >= 2 &&
            response.bodyBytes[0] == 0x2D &&
            response.bodyBytes[1] == 0x2D);

    if (!isMultipart) {
      final decoded = jsonDecode(response.body);
      final map = asJsonMap(decoded) ?? const <String, dynamic>{};
      final rawLabel = map['labelImage']?.toString();
      final rawReceipt = map['receiptImage']?.toString();
      return LabelResponse._fromMetadata(
        map,
        labelImageBytes: rawLabel != null && rawLabel.isNotEmpty
            ? base64.decode(rawLabel.replaceAll(RegExp(r'\s+'), ''))
            : null,
        receiptImageBytes: rawReceipt != null && rawReceipt.isNotEmpty
            ? base64.decode(rawReceipt.replaceAll(RegExp(r'\s+'), ''))
            : null,
      );
    }

    final parts = parseMultipartResponse(
      bodyBytes: response.bodyBytes,
      headers: response.headers,
    );

    Map<String, dynamic> metadata = const <String, dynamic>{};
    Uint8List? labelBytes;
    String? labelContentType;
    String? labelFileName;
    Uint8List? receiptBytes;

    for (final part in parts) {
      final partType = part.contentType?.toLowerCase() ?? '';
      final partName = part.name?.toLowerCase() ?? '';
      if (partType.contains('json')) {
        final decoded = jsonDecode(part.bodyText);
        metadata = asJsonMap(decoded) ?? const <String, dynamic>{};
      } else if (partName.contains('receipt')) {
        receiptBytes = part.decodeBinaryPayload();
      } else {
        labelBytes = part.decodeBinaryPayload();
        labelContentType = part.contentType;
        labelFileName = part.filename;
      }
    }

    return LabelResponse._fromMetadata(
      metadata,
      labelImageBytes: labelBytes,
      labelContentType: labelContentType,
      labelFileName: labelFileName,
      receiptImageBytes: receiptBytes,
    );
  }

  factory LabelResponse._fromMetadata(
    Map<String, dynamic> metadata, {
    Uint8List? labelImageBytes,
    String? labelContentType,
    String? labelFileName,
    Uint8List? receiptImageBytes,
  }) {
    final labelMeta = asJsonMap(metadata['labelMetadata']) ?? metadata;
    return LabelResponse(
      trackingNumber: labelMeta['trackingNumber']?.toString() ??
          metadata['trackingNumber']?.toString(),
      postage: asDouble(labelMeta['postage'] ?? metadata['postage']),
      routingInformation: labelMeta['routingInformation']?.toString(),
      zone: labelMeta['zone']?.toString(),
      labelImageBytes: labelImageBytes,
      labelContentType: labelContentType,
      labelFileName: labelFileName,
      receiptImageBytes: receiptImageBytes,
      metadata: metadata,
    );
  }

  static String? _findHeader(Map<String, String> headers, String target) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == target) return entry.value;
    }
    return null;
  }
}

/// Response from `DELETE /labels/v3/label/{trackingNumber}` or
/// `DELETE /international-labels/v3/international-label/{trackingNumber}`.
final class CancelLabelResponse {
  /// Cancellation or refund status.
  final String? status;

  /// Tracking number that was cancelled.
  final String? trackingNumber;

  /// Raw response map.
  final Map<String, dynamic> raw;

  /// Creates a [CancelLabelResponse].
  CancelLabelResponse({
    this.status,
    this.trackingNumber,
    Map<String, dynamic> raw = const {},
  }) : raw = Map<String, dynamic>.unmodifiable(raw);

  /// Parses a [CancelLabelResponse] from a JSON map.
  factory CancelLabelResponse.fromJson(Map<String, dynamic> json) =>
      CancelLabelResponse(
        status: json['status']?.toString(),
        trackingNumber: json['trackingNumber']?.toString(),
        raw: json,
      );
}
