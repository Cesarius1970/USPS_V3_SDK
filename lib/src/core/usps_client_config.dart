import 'retry_policy.dart';
import 'usps_environment.dart';

/// Configuration for [UspsClient].
///
/// Credentials are kept private in [toString] to avoid accidental secret leaks
/// in logs or error reports.
final class UspsClientConfig {
  /// USPS OAuth 2.0 consumer key (`client_id`).
  final String clientId;

  /// USPS OAuth 2.0 consumer secret (`client_secret`).
  final String clientSecret;

  /// Target USPS API environment.
  final UspsEnvironment environment;

  /// Retry policy for transient failures on idempotent requests.
  final RetryPolicy retryPolicy;

  /// Timeout applied to each individual HTTP request attempt.
  final Duration requestTimeout;

  /// Proactive refresh window before an access token's expiration timestamp.
  final Duration tokenRefreshBuffer;

  /// Optional custom `User-Agent` header value.
  final String? userAgent;

  /// Creates a [UspsClientConfig].
  ///
  /// Throws an [ArgumentError] if [clientId] or [clientSecret] is empty.
  UspsClientConfig({
    required this.clientId,
    required this.clientSecret,
    UspsEnvironment? environment,
    this.retryPolicy = const RetryPolicy(),
    this.requestTimeout = const Duration(seconds: 30),
    this.tokenRefreshBuffer = const Duration(minutes: 5),
    this.userAgent,
  }) : environment = environment ?? UspsEnvironment.production {
    if (clientId.trim().isEmpty) {
      throw ArgumentError.value(clientId, 'clientId', 'Must not be empty.');
    }
    if (clientSecret.trim().isEmpty) {
      throw ArgumentError.value(
        clientSecret,
        'clientSecret',
        'Must not be empty.',
      );
    }
  }

  @override
  String toString() => 'UspsClientConfig(environment: $environment, '
      'clientId: ${_redact(clientId)}, clientSecret: ***)';

  static String _redact(String value) {
    if (value.length <= 4) return '***';
    return '${value.substring(0, 2)}***${value.substring(value.length - 2)}';
  }
}
