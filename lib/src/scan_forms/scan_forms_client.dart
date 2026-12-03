import 'dart:convert';
import 'dart:typed_data';

import '../core/json_helpers.dart';
import '../core/multipart_parser.dart';
import '../core/usps_http_transport.dart';
import 'scan_forms_models.dart';

/// Client for the USPS SCAN Form v3 REST API (`/scan-forms/v3`).
final class ScanFormsClient {
  final UspsHttpTransport _transport;

  /// Creates a [ScanFormsClient].
  const ScanFormsClient(this._transport);

  /// Generates a USPS PS Form 5630 SCAN form (`POST /scan-forms/v3/scan-form`).
  ///
  /// Handles both `multipart/*` responses (JSON metadata + binary PDF/TIFF)
  /// and pure `application/json` responses.
  Future<ScanFormResponse> createScanForm(CreateScanFormRequest request) async {
    request.validate();
    final response = await _transport.sendRaw(
      'POST',
      '/scan-forms/v3/scan-form',
      headers: const <String, String>{
        'Content-Type': 'application/json',
        'Accept':
            'application/vnd.usps.scanform+json, application/json, multipart/form-data',
      },
      body: request.toJson(),
    );

    final contentType = _headerValue(response.headers, 'content-type') ?? '';
    final isMultipart = contentType.toLowerCase().contains('multipart/') ||
        _startsWithBoundary(response.bodyBytes);

    if (!isMultipart) {
      final decoded = jsonDecode(response.body);
      return ScanFormResponse.fromJson(
        asJsonMap(decoded) ?? const <String, dynamic>{},
      );
    }

    final parts = parseMultipartResponse(
      bodyBytes: response.bodyBytes,
      headers: response.headers,
    );

    Map<String, dynamic> metadata = const <String, dynamic>{};
    Uint8List? docBytes;
    String? docContentType;
    String? docFileName;

    for (final part in parts) {
      final partType = part.contentType?.toLowerCase() ?? '';
      if (partType.contains('json')) {
        final decoded = jsonDecode(part.bodyText);
        metadata = asJsonMap(decoded) ?? const <String, dynamic>{};
      } else {
        docBytes = part.decodeBinaryPayload();
        docContentType = part.contentType;
        docFileName = part.filename;
      }
    }

    return ScanFormResponse.fromJson(
      metadata,
      documentBytes: docBytes,
      documentContentType: docContentType,
      documentFileName: docFileName,
    );
  }

  static String? _headerValue(Map<String, String> headers, String target) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == target) return entry.value;
    }
    return null;
  }

  static bool _startsWithBoundary(Uint8List bytes) {
    if (bytes.length < 2) return false;
    return bytes[0] == 0x2D && bytes[1] == 0x2D; // "--"
  }
}
