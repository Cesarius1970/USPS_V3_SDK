import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'error_parser.dart';
import 'oauth_token.dart';
import 'usps_client_config.dart';
import 'usps_exception.dart';

/// Concurrency-safe OAuth 2.0 `client_credentials` token provider for USPS v3.
///
/// Caches the active [OAuthToken] in memory, refreshes proactively within
/// [UspsClientConfig.tokenRefreshBuffer], and deduplicates concurrent refresh
/// calls so only one `/oauth2/v3/token` request is in flight at a time.
final class OAuthTokenProvider {
  /// Endpoint path for USPS v3 OAuth2 token issuance.
  static const String tokenPath = '/oauth2/v3/token';

  final UspsClientConfig _config;
  final http.Client _httpClient;
  final DateTime Function() _clock;

  OAuthToken? _cachedToken;
  Future<OAuthToken>? _inFlightRefresh;

  /// Creates an [OAuthTokenProvider].
  OAuthTokenProvider({
    required UspsClientConfig config,
    required http.Client httpClient,
    DateTime Function()? clock,
  })  : _config = config,
        _httpClient = httpClient,
        _clock = clock ?? DateTime.now;

  /// Returns a valid [OAuthToken], refreshing if absent, expired, or when
  /// [forceRefresh] is `true`.
  Future<OAuthToken> getValidToken({bool forceRefresh = false}) {
    final cached = _cachedToken;
    if (!forceRefresh &&
        cached != null &&
        !cached.isExpiredAt(_clock(), buffer: _config.tokenRefreshBuffer)) {
      return Future<OAuthToken>.value(cached);
    }

    final inFlight = _inFlightRefresh;
    if (inFlight != null) {
      return inFlight;
    }

    final future = _fetchToken();
    _inFlightRefresh = future;
    return future.whenComplete(() {
      if (identical(_inFlightRefresh, future)) {
        _inFlightRefresh = null;
      }
    });
  }

  /// Clears any cached token so the next [getValidToken] call fetches a new one.
  void invalidate() {
    _cachedToken = null;
  }

  Future<OAuthToken> _fetchToken() async {
    final uri = _config.environment.resolve(tokenPath);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (_config.userAgent != null) 'User-Agent': _config.userAgent!,
    };
    final payload = jsonEncode(<String, String>{
      'client_id': _config.clientId,
      'client_secret': _config.clientSecret,
      'grant_type': 'client_credentials',
    });

    final http.Response response;
    try {
      response = await _httpClient
          .post(uri, headers: headers, body: payload)
          .timeout(_config.requestTimeout);
    } on TimeoutException catch (e) {
      throw UspsTransportException(
        'OAuth2 token request timed out after ${_config.requestTimeout}.',
        isTimeout: true,
        cause: e,
      );
    } on http.ClientException catch (e) {
      throw UspsTransportException(
        'OAuth2 token request failed: ${e.message}',
        cause: e,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw parseUspsErrorResponse(
        statusCode: response.statusCode,
        body: response.body,
        headers: response.headers,
        isOAuthEndpoint: true,
        clock: _clock,
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
            'Expected JSON object from token endpoint.');
      }
      final token = OAuthToken.fromJson(decoded, clock: _clock);
      _cachedToken = token;
      return token;
    } on FormatException catch (e) {
      throw UspsAuthException(
        'Invalid OAuth2 token response payload: ${e.message}',
        statusCode: response.statusCode,
        cause: e,
      );
    }
  }
}
