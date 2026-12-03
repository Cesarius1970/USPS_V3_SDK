import 'dart:typed_data';

import '../addresses/address_models.dart';
import '../core/json_helpers.dart';
import '../core/usps_exception.dart';
import '../prices/prices_enums.dart';

/// Output image format for USPS SCAN Form generation.
enum ScanFormImageType {
  /// PDF document.
  pdf('PDF'),

  /// TIFF image.
  tiff('TIFF'),

  /// Unrecognized image type.
  unknown('UNKNOWN');

  /// Raw USPS API string value.
  final String value;

  const ScanFormImageType(this.value);

  /// Parses a [ScanFormImageType] from a raw string.
  factory ScanFormImageType.fromValue(String? raw) {
    if (raw == null) return ScanFormImageType.unknown;
    final normalized = raw.trim().toUpperCase();
    for (final entry in values) {
      if (entry.value == normalized) return entry;
    }
    return ScanFormImageType.unknown;
  }
}

/// Origin/sender address for a USPS SCAN Form request.
final class ScanFormFromAddress {
  /// Sender first name.
  final String? firstName;

  /// Sender last name.
  final String? lastName;

  /// Sender firm or company name.
  final String? firm;

  /// Postal street address.
  final PostalAddress address;

  /// Creates a [ScanFormFromAddress].
  const ScanFormFromAddress({
    this.firstName,
    this.lastName,
    this.firm,
    required this.address,
  });

  /// Parses a [ScanFormFromAddress] from a JSON map.
  factory ScanFormFromAddress.fromJson(Map<String, dynamic> json) {
    final nestedAddress = asJsonMap(json['address']);
    return ScanFormFromAddress(
      firstName: json['firstName']?.toString(),
      lastName: json['lastName']?.toString(),
      firm: json['firm']?.toString(),
      address: PostalAddress.fromJson(nestedAddress ?? json),
    );
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'firstName': firstName,
        'lastName': lastName,
        'firm': firm,
        'address': address.toJson(),
      });
}

/// Shipment selector for `POST /scan-forms/v3/scan-form`.
///
/// Provide one of [trackingNumbers], [mid], or [manifestMid].
final class ScanFormShipment {
  /// List of tracking numbers to include on the SCAN form.
  final List<String>? trackingNumbers;

  /// Nine-digit Mailer ID (MID).
  final String? mid;

  /// Manifest MID.
  final String? manifestMid;

  /// Creates a [ScanFormShipment] from tracking numbers.
  const ScanFormShipment.trackingNumbers(List<String> this.trackingNumbers)
      : mid = null,
        manifestMid = null;

  /// Creates a [ScanFormShipment] from a Mailer ID (`MID`).
  const ScanFormShipment.mid(String this.mid)
      : trackingNumbers = null,
        manifestMid = null;

  /// Creates a [ScanFormShipment] from a `manifestMID`.
  const ScanFormShipment.manifestMid(String this.manifestMid)
      : trackingNumbers = null,
        mid = null;

  /// Validates that at least one shipment selector is populated.
  void validate() {
    final hasTracking = trackingNumbers != null && trackingNumbers!.isNotEmpty;
    final hasMid = mid?.trim().isNotEmpty ?? false;
    final hasManifestMid = manifestMid?.trim().isNotEmpty ?? false;
    if (!hasTracking && !hasMid && !hasManifestMid) {
      throw const UspsValidationException(
        'Provide trackingNumbers, mid, or manifestMid in ScanFormShipment.',
        field: 'shipment',
      );
    }
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'trackingNumbers': trackingNumbers,
        'MID': mid,
        'manifestMID': manifestMid,
      });
}

/// Request body for `POST /scan-forms/v3/scan-form`.
final class CreateScanFormRequest {
  /// USPS form number (typically `'5630'`).
  final String form;

  /// Output document format (`PDF` or `TIFF`).
  final ScanFormImageType imageType;

  /// Label/page layout type (typically `'8.5x11LABEL'`).
  final String labelType;

  /// Mailing date (`YYYY-MM-DD`).
  final String mailingDate;

  /// Five-digit entry facility ZIP code.
  final String entryFacilityZipCode;

  /// Optional four-digit entry facility ZIP+4.
  final String? entryFacilityZipPlus4;

  /// Destination entry facility type.
  final DestinationEntryFacilityType destinationEntryFacilityType;

  /// Whether to overwrite the mailing date on included labels.
  final bool overwriteMailingDate;

  /// Shipment selector (tracking numbers, MID, or manifest MID).
  final ScanFormShipment shipment;

  /// Sender address.
  final ScanFormFromAddress fromAddress;

  /// Creates a [CreateScanFormRequest].
  const CreateScanFormRequest({
    this.form = '5630',
    this.imageType = ScanFormImageType.pdf,
    this.labelType = '8.5x11LABEL',
    required this.mailingDate,
    required this.entryFacilityZipCode,
    this.entryFacilityZipPlus4,
    this.destinationEntryFacilityType = DestinationEntryFacilityType.none,
    this.overwriteMailingDate = false,
    required this.shipment,
    required this.fromAddress,
  });

  /// Validates required fields before sending.
  void validate() {
    if (mailingDate.trim().isEmpty) {
      throw const UspsValidationException(
        'mailingDate is required.',
        field: 'mailingDate',
      );
    }
    if (entryFacilityZipCode.trim().isEmpty) {
      throw const UspsValidationException(
        'entryFacilityZipCode is required.',
        field: 'entryFacilityZipCode',
      );
    }
    shipment.validate();
  }

  /// Serializes to JSON.
  Map<String, dynamic> toJson() => stripNulls(<String, dynamic>{
        'form': form,
        'imageType': imageType.value,
        'labelType': labelType,
        'mailingDate': mailingDate,
        'entryFacilityZIPCode': entryFacilityZipCode,
        'entryFacilityZIPPlus4': entryFacilityZipPlus4,
        'destinationEntryFacilityType': destinationEntryFacilityType.value,
        'overwriteMailingDate': overwriteMailingDate,
        'shipment': shipment.toJson(),
        'fromAddress': fromAddress.toJson(),
      });
}

/// Response from `POST /scan-forms/v3/scan-form`.
final class ScanFormResponse {
  /// Form number (e.g. `'5630'`).
  final String? form;

  /// Output image type.
  final ScanFormImageType imageType;

  /// Label/page layout type.
  final String? labelType;

  /// Mailing date (`YYYY-MM-DD`).
  final String? mailingDate;

  /// Entry facility ZIP code.
  final String? entryFacilityZipCode;

  /// Assigned USPS manifest number.
  final String? manifestNumber;

  /// Tracking numbers included in the generated SCAN form.
  final List<String> trackingNumbers;

  /// Sender address echoed by USPS.
  final ScanFormFromAddress? fromAddress;

  /// Binary SCAN form document bytes (PDF/TIFF), if returned.
  final Uint8List? documentBytes;

  /// MIME content type of [documentBytes] (e.g. `application/pdf`).
  final String? documentContentType;

  /// Filename reported in `Content-Disposition` (e.g. `label.pdf`).
  final String? documentFileName;

  /// Creates a [ScanFormResponse].
  ScanFormResponse({
    this.form,
    this.imageType = ScanFormImageType.unknown,
    this.labelType,
    this.mailingDate,
    this.entryFacilityZipCode,
    this.manifestNumber,
    List<String> trackingNumbers = const [],
    this.fromAddress,
    this.documentBytes,
    this.documentContentType,
    this.documentFileName,
  }) : trackingNumbers = List<String>.unmodifiable(trackingNumbers);

  /// Parses a [ScanFormResponse] from JSON metadata and optional binary parts.
  factory ScanFormResponse.fromJson(
    Map<String, dynamic> json, {
    Uint8List? documentBytes,
    String? documentContentType,
    String? documentFileName,
  }) {
    final fromAddrMap = asJsonMap(json['fromAddress']);
    return ScanFormResponse(
      form: json['form']?.toString(),
      imageType: ScanFormImageType.fromValue(json['imageType']?.toString()),
      labelType: json['labelType']?.toString(),
      mailingDate: json['mailingDate']?.toString(),
      entryFacilityZipCode: json['entryFacilityZIPCode']?.toString(),
      manifestNumber: json['manifestNumber']?.toString(),
      trackingNumbers: asJsonList(
        json['trackingNumbers'],
      ).map((e) => e.toString()).toList(),
      fromAddress: fromAddrMap == null
          ? null
          : ScanFormFromAddress.fromJson(fromAddrMap),
      documentBytes: documentBytes,
      documentContentType: documentContentType,
      documentFileName: documentFileName,
    );
  }
}
