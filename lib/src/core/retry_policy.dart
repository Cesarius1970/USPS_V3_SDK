import 'dart:math' as math;

/// Retry and backoff policy for transient USPS API failures.
///
/// By default, retries only idempotent HTTP methods (`GET`, `HEAD`, `PUT`,
/// `DELETE`, `OPTIONS`) on `429 Too Many Requests` and transient `5xx`
/// responses (`500`, `502`, `503`, `504`).
final class RetryPolicy {
  /// Disables automatic retries.
  static const RetryPolicy none = RetryPolicy(maxRetries: 0);

  /// Maximum number of retry attempts after the initial request fails.
  final int maxRetries;

  /// Initial backoff delay before the first retry.
  final Duration initialDelay;

  /// Maximum backoff delay cap between retries.
  final Duration maxDelay;

  /// Exponential multiplier applied per attempt.
  final double backoffMultiplier;

  /// Whether to apply random full jitter to computed backoff delays.
  final bool useJitter;

  /// Whether to honor HTTP `Retry-After` headers when present.
  final bool respectRetryAfter;

  /// Creates a [RetryPolicy].
  const RetryPolicy({
    this.maxRetries = 3,
    this.initialDelay = const Duration(milliseconds: 500),
    this.maxDelay = const Duration(seconds: 30),
    this.backoffMultiplier = 2.0,
    this.useJitter = true,
    this.respectRetryAfter = true,
  })  : assert(maxRetries >= 0, 'maxRetries must be >= 0'),
        assert(backoffMultiplier >= 1.0, 'backoffMultiplier must be >= 1.0');

  /// Returns `true` if [method] is safe to retry automatically.
  static bool isIdempotentMethod(String method) {
    switch (method.toUpperCase()) {
      case 'GET':
      case 'HEAD':
      case 'PUT':
      case 'DELETE':
      case 'OPTIONS':
        return true;
      default:
        return false;
    }
  }

  /// Returns `true` if [statusCode] represents a transient retryable error.
  static bool isRetryableStatus(int statusCode) =>
      statusCode == 429 ||
      statusCode == 500 ||
      statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504;

  /// Computes the delay before retry [attempt] (1-indexed).
  ///
  /// When [respectRetryAfter] is `true` and [retryAfter] is provided, the
  /// server-requested duration is used (capped at [maxDelay]).
  Duration computeDelay(
    int attempt, {
    Duration? retryAfter,
    math.Random? random,
  }) {
    if (respectRetryAfter && retryAfter != null && !retryAfter.isNegative) {
      return retryAfter > maxDelay ? maxDelay : retryAfter;
    }

    final exponent = attempt > 0 ? attempt - 1 : 0;
    final rawMs =
        initialDelay.inMilliseconds * math.pow(backoffMultiplier, exponent);
    final cappedMs = math.min(rawMs, maxDelay.inMilliseconds.toDouble());
    final finalMs = useJitter
        ? ((random ?? math.Random()).nextDouble() * cappedMs).round()
        : cappedMs.round();

    return Duration(milliseconds: finalMs);
  }
}
