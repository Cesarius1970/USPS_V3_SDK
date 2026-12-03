import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'error_parser.dart';
import 'oauth_token_provider.dart';
import 'retry_policy.dart';
import 'usps_client_config.dart';
import 'usps_exception.dart';

/// Raw HTTP response returned by [UspsHttpTransport].
final class UspsRawResponse {
  /// HTTP status code.
  final int statusCode;

  /// Response headers (lowercase keys normalized by `package:http`).
  final Map<String, String> headers;

  /// Raw response bytes.
  final Uint8List bodyBytes;

  /// Creates a [UspsRawResponse].
  const UspsRawResponse({
    required this.statusCode,
    required this.headers,
    required this.bodyBytes,
  });

  /// Decodes [bodyBytes] as UTF-8 text.
  String get body => utf8.decode(bodyBytes);
}

/// Authenticated HTTP transport with retry, rate-limit handling, and 401
/// token refresh recovery.
final class UspsHttpTransport {
  final UspsClientConfig _config;
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final OAuthTokenProvider _tokenProvider;
  final Future<void> Function(Duration) _delay;
  final math.Random? _random;
  final DateTime Function() _clock;

  bool _closed = false;

  /// Creates a [UspsHttpTransport].
  UspsHttpTransport({
    required UspsClientConfig config,
    required http.Client httpClient,
    required bool ownsHttpClient,
    required OAuthTokenProvider tokenProvider,
    Future<void> Function(Duration)? delay,
    math.Random? random,
    DateTime Function()? clock,
  })  : _config = config,
        _httpClient = httpClient,
        _ownsHttpClient = ownsHttpClient,
        _tokenProvider = tokenProvider,
        _delay = delay ?? Future<void>.delayed,
        _random = random,
        _clock = clock ?? DateTime.now;

  /// Sends an authenticated request and decodes a JSON object or list response.
  ///
  /// Returns an empty map if the server responds with `204 No Content` or an
  /// empty body.
  Future<dynamic> sendJson(
    String method,
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    Object? body,
  }) async {
    final mergedHeaders = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      ...?headers,
    };

    final encodedBody =
        body == null ? null : (body is String ? body : jsonEncode(body));

    final response = await sendRaw(
      method,
      path,
      queryParameters: queryParameters,
      headers: mergedHeaders,
      body: encodedBody,
    );

    if (response.statusCode == 204 || response.bodyBytes.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      return jsonDecode(response.body);
    } on FormatException catch (e) {
      throw UspsTransportException(
        'Failed to decode JSON response from $method $path: ${e.message}',
        statusCode: response.statusCode,
        cause: e,
      );
    }
  }

  /// Sends an authenticated HTTP request and returns the raw response bytes.
  Future<UspsRawResponse> sendRaw(
    String method,
    String path, {
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
    Object? body,
  }) async {
    if (_closed) {
      throw StateError('UspsClient has already been closed.');
    }

    final normalizedMethod = method.toUpperCase();
    final uri = _config.environment.resolve(path, queryParameters);
    final canRetry = RetryPolicy.isIdempotentMethod(normalizedMethod);
    final maxAttempts = canRetry ? _config.retryPolicy.maxRetries + 1 : 1;

    var authRetried = false;

    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      final token = await _tokenProvider.getValidToken();
      final request = http.Request(normalizedMethod, uri);
      request.headers.addAll(<String, String>{
        'Authorization': '${token.tokenType} ${token.accessToken}',
        if (_config.userAgent != null) 'User-Agent': _config.userAgent!,
        ...?headers,
      });

      if (body is List<int>) {
        request.bodyBytes = body;
      } else if (body is String) {
        request.body = body;
      } else if (body != null) {
        request.body = jsonEncode(body);
      }

      final http.Response response;
      try {
        final streamed =
            await _httpClient.send(request).timeout(_config.requestTimeout);
        response = await http.Response.fromStream(
          streamed,
        ).timeout(_config.requestTimeout);
      } on TimeoutException catch (e) {
        if (attempt < maxAttempts) {
          await _delay(
            _config.retryPolicy.computeDelay(attempt, random: _random),
          );
          continue;
        }
        throw UspsTransportException(
          'Request $normalizedMethod $path timed out after '
          '${_config.requestTimeout}.',
          isTimeout: true,
          cause: e,
        );
      } on http.ClientException catch (e) {
        if (attempt < maxAttempts) {
          await _delay(
            _config.retryPolicy.computeDelay(attempt, random: _random),
          );
          continue;
        }
        throw UspsTransportException(
          'HTTP transport error on $normalizedMethod $path: ${e.message}',
          cause: e,
        );
      }

      if (response.statusCode == 401 && !authRetried) {
        authRetried = true;
        _tokenProvider.invalidate();
        await _tokenProvider.getValidToken(forceRefresh: true);
        // Do not consume a retry-policy attempt for a single 401 refresh.
        attempt--;
        continue;
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return UspsRawResponse(
          statusCode: response.statusCode,
          headers: response.headers,
          bodyBytes: response.bodyBytes,
        );
      }

      if (canRetry &&
          attempt < maxAttempts &&
          RetryPolicy.isRetryableStatus(response.statusCode)) {
        final retryAfter = response.statusCode == 429
            ? parseRetryAfterHeader(response.headers, clock: _clock)
            : null;
        final delayDuration = _config.retryPolicy.computeDelay(
          attempt,
          retryAfter: retryAfter,
          random: _random,
        );
        await _delay(delayDuration);
        continue;
      }

      throw parseUspsErrorResponse(
        statusCode: response.statusCode,
        body: response.body,
        headers: response.headers,
        clock: _clock,
      );
    }

    // Unreachable because the loop either returns or throws on the final attempt.
    throw StateError(
        'Unexpected end of retry loop for $normalizedMethod $path.');
  }

  /// Closes the underlying `http.Client` if it was created by this SDK.
  void close() {
    if (_closed) return;
    _closed = true;
    if (_ownsHttpClient) {
      _httpClient.close();
    }
  }
}
