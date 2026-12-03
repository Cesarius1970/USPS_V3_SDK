import 'dart:convert';
import 'dart:io';

import 'usps_exception.dart';

/// Parses an HTTP `Retry-After` header value (integer seconds or HTTP-date)
/// into a [Duration], returning `null` if absent or unparseable.
Duration? parseRetryAfterHeader(
  Map<String, String>? headers, {
  DateTime Function()? clock,
}) {
  if (headers == null || headers.isEmpty) return null;

  String? rawValue;
  for (final entry in headers.entries) {
    if (entry.key.toLowerCase() == 'retry-after') {
      rawValue = entry.value.trim();
      break;
    }
  }
  if (rawValue == null || rawValue.isEmpty) return null;

  final seconds = int.tryParse(rawValue);
  if (seconds != null) {
    return seconds <= 0 ? Duration.zero : Duration(seconds: seconds);
  }

  try {
    final retryDate = HttpDate.parse(rawValue).toUtc();
    final now = (clock ?? DateTime.now)().toUtc();
    final delta = retryDate.difference(now);
    return delta.isNegative ? Duration.zero : delta;
  } on HttpException {
    return null;
  }
}

/// Converts a non-2xx USPS HTTP response into a typed [UspsException].
UspsException parseUspsErrorResponse({
  required int statusCode,
  required String body,
  Map<String, String>? headers,
  bool isOAuthEndpoint = false,
  DateTime Function()? clock,
}) {
  final retryAfter =
      statusCode == 429 ? parseRetryAfterHeader(headers, clock: clock) : null;

  Map<String, dynamic>? jsonBody;
  if (body.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        jsonBody = decoded;
      }
    } on FormatException {
      // Non-JSON error body (e.g., proxy HTML/plain text) falls back below.
    }
  }

  if (isOAuthEndpoint) {
    final oauthError = jsonBody?['error'];
    if (oauthError is String) {
      final description = jsonBody?['error_description']?.toString();
      return UspsAuthException(
        description ?? oauthError,
        statusCode: statusCode,
        errorCode: oauthError,
        errorDescription: description,
      );
    }
  }

  final apiVersion = jsonBody?['apiVersion']?.toString();
  final errorObj = jsonBody?['error'];
  String? errorCode;
  String? message;
  final details = <UspsErrorDetail>[];

  if (errorObj is Map<String, dynamic>) {
    errorCode = errorObj['code']?.toString();
    message = errorObj['message']?.toString();
    final rawErrors = errorObj['errors'];
    if (rawErrors is List) {
      for (final item in rawErrors) {
        if (item is Map<String, dynamic>) {
          details.add(UspsErrorDetail.fromJson(item));
        }
      }
    }
  } else if (errorObj is String) {
    errorCode = errorObj;
    message = jsonBody?['error_description']?.toString() ?? errorObj;
  }

  final resolvedMessage = message ??
      (details.isNotEmpty
          ? details.first.detail ?? details.first.title
          : null) ??
      'USPS API request failed with HTTP $statusCode.';

  if (statusCode == 429) {
    return UspsRateLimitException(
      resolvedMessage,
      statusCode: statusCode,
      retryAfter: retryAfter,
      apiVersion: apiVersion,
      errorCode: errorCode,
      errors: details,
      rawBody: body.isEmpty ? null : body,
    );
  }

  if (statusCode == 401 || (isOAuthEndpoint && statusCode >= 400)) {
    return UspsAuthException(
      resolvedMessage,
      statusCode: statusCode,
      errorCode: errorCode,
      errorDescription: details.isNotEmpty ? details.first.detail : null,
    );
  }

  return UspsApiException(
    resolvedMessage,
    statusCode: statusCode,
    apiVersion: apiVersion,
    errorCode: errorCode,
    errors: details,
    rawBody: body.isEmpty ? null : body,
  );
}
