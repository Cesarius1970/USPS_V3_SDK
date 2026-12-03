/// OAuth 2.0 access token issued by the USPS `/oauth2/v3/token` endpoint.
final class OAuthToken {
  /// Bearer access token string.
  final String accessToken;

  /// Token type reported by the server (typically `Bearer`).
  final String tokenType;

  /// UTC timestamp when this token expires.
  final DateTime expiresAt;

  /// Optional space-delimited scope string granted to the token.
  final String? scope;

  /// Creates an [OAuthToken].
  const OAuthToken({
    required this.accessToken,
    required this.tokenType,
    required this.expiresAt,
    this.scope,
  });

  /// Parses an [OAuthToken] from a USPS OAuth2 token response JSON map.
  factory OAuthToken.fromJson(
    Map<String, dynamic> json, {
    DateTime Function()? clock,
  }) {
    final accessToken = json['access_token']?.toString();
    if (accessToken == null || accessToken.isEmpty) {
      throw const FormatException('Missing or empty access_token in response.');
    }

    final tokenType = json['token_type']?.toString() ?? 'Bearer';
    final rawExpiresIn = json['expires_in'];
    final expiresInSeconds = switch (rawExpiresIn) {
      int value => value,
      num value => value.toInt(),
      String value => int.tryParse(value) ?? 0,
      _ => 0,
    };

    final now = (clock ?? DateTime.now)().toUtc();
    return OAuthToken(
      accessToken: accessToken,
      tokenType: tokenType,
      expiresAt: now.add(Duration(seconds: expiresInSeconds)),
      scope: json['scope']?.toString(),
    );
  }

  /// Returns `true` if this token is expired or within [buffer] of expiring at
  /// [now] (UTC).
  bool isExpiredAt(DateTime now, {Duration buffer = Duration.zero}) {
    final effectiveExpiry = expiresAt.subtract(buffer);
    return !now.toUtc().isBefore(effectiveExpiry);
  }

  @override
  String toString() =>
      'OAuthToken(tokenType: $tokenType, expiresAt: $expiresAt, '
      'accessToken: ***)';
}
