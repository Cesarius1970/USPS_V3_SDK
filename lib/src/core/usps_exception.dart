/// Granular error entry returned inside a USPS v3 error envelope.
final class UspsErrorDetail {
  /// Sub-status code or HTTP status indicator.
  final String? status;

  /// USPS subordinate error code.
  final String? code;

  /// Short human-readable error category title.
  final String? title;

  /// Detailed description of the specific failure.
  final String? detail;

  /// Request field, query parameter, or header that caused the error.
  final String? sourceParameter;

  /// Example of a valid value for [sourceParameter], if provided by USPS.
  final String? sourceExample;

  /// Creates a [UspsErrorDetail].
  const UspsErrorDetail({
    this.status,
    this.code,
    this.title,
    this.detail,
    this.sourceParameter,
    this.sourceExample,
  });

  /// Parses a [UspsErrorDetail] from a JSON object.
  factory UspsErrorDetail.fromJson(Map<String, dynamic> json) {
    final source = json['source'];
    final sourceMap = source is Map<String, dynamic> ? source : null;
    return UspsErrorDetail(
      status: json['status']?.toString(),
      code: json['code']?.toString(),
      title: json['title']?.toString(),
      detail: json['detail']?.toString(),
      sourceParameter: sourceMap?['parameter']?.toString(),
      sourceExample: sourceMap?['example']?.toString(),
    );
  }

  @override
  String toString() {
    final parts = <String>[
      if (code != null) 'code: $code',
      if (title != null) 'title: $title',
      if (detail != null) 'detail: $detail',
      if (sourceParameter != null) 'parameter: $sourceParameter',
    ];
    return 'UspsErrorDetail(${parts.join(', ')})';
  }
}

/// Base sealed exception for all failures raised by `usps_v3_sdk`.
sealed class UspsException implements Exception {
  /// Human-readable description of the failure.
  final String message;

  /// HTTP status code if the failure originated from an HTTP response.
  final int? statusCode;

  /// Underlying cause, if any.
  final Object? cause;

  /// Creates a [UspsException].
  const UspsException(this.message, {this.statusCode, this.cause});

  @override
  String toString() {
    final status = statusCode != null ? ' (HTTP $statusCode)' : '';
    return '$runtimeType$status: $message';
  }
}

/// Structured API error returned by USPS v3 resource endpoints.
final class UspsApiException extends UspsException {
  /// USPS API version path reported in the error envelope (e.g. `/tracking/v3`).
  final String? apiVersion;

  /// Top-level error code from the USPS `error.code` field.
  final String? errorCode;

  /// Detailed sub-errors reported by USPS.
  final List<UspsErrorDetail> errors;

  /// Raw response body, if available.
  final String? rawBody;

  /// Creates a [UspsApiException].
  UspsApiException(
    super.message, {
    required int super.statusCode,
    this.apiVersion,
    this.errorCode,
    List<UspsErrorDetail> errors = const [],
    this.rawBody,
    super.cause,
  }) : errors = List<UspsErrorDetail>.unmodifiable(errors);
}

/// Authentication or authorization failure (OAuth2 token exchange or 401/403).
final class UspsAuthException extends UspsException {
  /// OAuth2 error identifier (e.g., `invalid_client`).
  final String? errorCode;

  /// OAuth2 error description returned by the token endpoint.
  final String? errorDescription;

  /// Creates a [UspsAuthException].
  const UspsAuthException(
    super.message, {
    super.statusCode,
    this.errorCode,
    this.errorDescription,
    super.cause,
  });
}

/// Rate-limit failure (`429 Too Many Requests`) after retries are exhausted or
/// disallowed.
final class UspsRateLimitException extends UspsApiException {
  /// Server-requested wait duration parsed from the `Retry-After` header.
  final Duration? retryAfter;

  /// Creates a [UspsRateLimitException].
  UspsRateLimitException(
    super.message, {
    super.statusCode = 429,
    this.retryAfter,
    super.apiVersion,
    super.errorCode,
    super.errors,
    super.rawBody,
    super.cause,
  });
}

/// Network, timeout, or response-decoding transport failure.
final class UspsTransportException extends UspsException {
  /// Whether this failure was caused by a request timeout.
  final bool isTimeout;

  /// Creates a [UspsTransportException].
  const UspsTransportException(
    super.message, {
    this.isTimeout = false,
    super.statusCode,
    super.cause,
  });
}

/// Client-side request validation failure raised before sending an HTTP call.
final class UspsValidationException extends UspsException {
  /// Name of the invalid field, if applicable.
  final String? field;

  /// Creates a [UspsValidationException].
  const UspsValidationException(super.message, {this.field})
      : super(statusCode: null);
}
