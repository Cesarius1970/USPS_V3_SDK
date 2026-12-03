import 'dart:convert';
import 'dart:typed_data';

import 'usps_exception.dart';

/// A single parsed part from a USPS `multipart/*` HTTP response.
final class MultipartPart {
  /// Lowercased part headers.
  final Map<String, String> headers;

  /// Part `Content-Type` media type, if present.
  final String? contentType;

  /// Part `name` parameter from `Content-Disposition`, if present.
  final String? name;

  /// Part `filename` parameter from `Content-Disposition`, if present.
  final String? filename;

  /// Raw bytes of the part body.
  final Uint8List bodyBytes;

  /// Creates a [MultipartPart].
  const MultipartPart({
    required this.headers,
    this.contentType,
    this.name,
    this.filename,
    required this.bodyBytes,
  });

  /// Decodes [bodyBytes] as UTF-8 text.
  String get bodyText => utf8.decode(bodyBytes);

  /// Returns decoded binary bytes, automatically decoding base64 when
  /// `Content-Transfer-Encoding: base64` is set or when an image/PDF part
  /// contains ASCII base64 payload (as returned by USPS sample fixtures).
  Uint8List decodeBinaryPayload() {
    final encoding = headers['content-transfer-encoding']?.trim().toLowerCase();
    if (encoding == 'base64') {
      return base64.decode(_stripWhitespace(bodyText));
    }

    final media = contentType?.toLowerCase() ?? '';
    final isBinaryMedia = media.contains('pdf') ||
        media.contains('image/') ||
        media.contains('octet-stream');
    if (isBinaryMedia && _looksLikeBase64Document(bodyBytes)) {
      try {
        return base64.decode(_stripWhitespace(bodyText));
      } on FormatException {
        return bodyBytes;
      }
    }
    return bodyBytes;
  }

  static String _stripWhitespace(String input) =>
      input.replaceAll(RegExp(r'\s+'), '');

  static bool _looksLikeBase64Document(Uint8List bytes) {
    if (bytes.length < 8) return false;
    // Raw PDF starts with "%PDF", raw PNG with 0x89 0x50 0x4E 0x47.
    if (bytes[0] == 0x25 && bytes[1] == 0x50) return false;
    if (bytes[0] == 0x89 && bytes[1] == 0x50) return false;
    final prefix = ascii.decode(bytes.sublist(0, 6), allowInvalid: true);
    return prefix.startsWith('JVBERi') ||
        prefix.startsWith('iVBORw') ||
        prefix.startsWith('SUkq') ||
        prefix.startsWith('TU0A');
  }
}

/// Parses a `multipart/*` HTTP response into a list of [MultipartPart]s.
List<MultipartPart> parseMultipartResponse({
  required Uint8List bodyBytes,
  Map<String, String>? headers,
}) {
  final contentTypeHeader = _findHeader(headers, 'content-type');
  var boundary = _extractBoundary(contentTypeHeader);
  boundary ??= _sniffBoundary(bodyBytes);

  if (boundary == null || boundary.isEmpty) {
    throw const UspsTransportException(
      'Unable to determine multipart boundary in USPS response.',
    );
  }

  final rawText = latin1.decode(bodyBytes);
  final delimiter = '--$boundary';
  final segments = rawText.split(delimiter);
  final parts = <MultipartPart>[];

  // Segment 0 is the preamble before the first boundary.
  for (var i = 1; i < segments.length; i++) {
    var segment = segments[i];
    if (segment.startsWith('--')) break; // Closing boundary `--boundary--`.

    // Strip leading CRLF or LF right after the boundary line.
    if (segment.startsWith('\r\n')) {
      segment = segment.substring(2);
    } else if (segment.startsWith('\n')) {
      segment = segment.substring(1);
    }

    // Strip trailing CRLF or LF right before the next boundary.
    if (segment.endsWith('\r\n')) {
      segment = segment.substring(0, segment.length - 2);
    } else if (segment.endsWith('\n')) {
      segment = segment.substring(0, segment.length - 1);
    }

    final headerSplit = _splitHeadersAndBody(segment);
    if (headerSplit == null) continue;

    final partHeaders = _parsePartHeaders(headerSplit.$1);
    final partBodyBytes = Uint8List.fromList(latin1.encode(headerSplit.$2));
    final disposition = partHeaders['content-disposition'];

    parts.add(
      MultipartPart(
        headers: partHeaders,
        contentType: partHeaders['content-type']?.split(';').first.trim(),
        name: _extractParam(disposition, 'name'),
        filename: _extractParam(disposition, 'filename'),
        bodyBytes: partBodyBytes,
      ),
    );
  }

  return parts;
}

String? _findHeader(Map<String, String>? headers, String target) {
  if (headers == null) return null;
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == target) return entry.value;
  }
  return null;
}

String? _extractBoundary(String? contentType) {
  if (contentType == null) return null;
  final match = RegExp(
    r'boundary=(?:"([^"]+)"|([^\s;]+))',
    caseSensitive: false,
  ).firstMatch(contentType);
  return match?.group(1) ?? match?.group(2);
}

String? _sniffBoundary(Uint8List bodyBytes) {
  final headLen = bodyBytes.length < 256 ? bodyBytes.length : 256;
  final head = latin1.decode(bodyBytes.sublist(0, headLen));
  final lineEnd = head.indexOf('\n');
  final firstLine = (lineEnd == -1 ? head : head.substring(0, lineEnd)).trim();
  if (firstLine.startsWith('--') && firstLine.length > 2) {
    return firstLine.substring(2);
  }
  return null;
}

(String, String)? _splitHeadersAndBody(String segment) {
  final crlfIndex = segment.indexOf('\r\n\r\n');
  if (crlfIndex != -1) {
    return (
      segment.substring(0, crlfIndex),
      segment.substring(crlfIndex + 4),
    );
  }
  final lfIndex = segment.indexOf('\n\n');
  if (lfIndex != -1) {
    return (segment.substring(0, lfIndex), segment.substring(lfIndex + 2));
  }
  return null;
}

Map<String, String> _parsePartHeaders(String rawHeaders) {
  final headers = <String, String>{};
  for (final line in rawHeaders.split(RegExp(r'\r?\n'))) {
    final colon = line.indexOf(':');
    if (colon <= 0) continue;
    final key = line.substring(0, colon).trim().toLowerCase();
    final value = line.substring(colon + 1).trim();
    headers[key] = value;
  }
  return headers;
}

String? _extractParam(String? headerValue, String paramName) {
  if (headerValue == null) return null;
  final match = RegExp(
    '$paramName="([^"]+)"',
    caseSensitive: false,
  ).firstMatch(headerValue);
  return match?.group(1);
}
