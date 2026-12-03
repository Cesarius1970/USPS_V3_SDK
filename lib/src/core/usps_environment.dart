/// Target USPS v3 API environment configuration.
final class UspsEnvironment {
  /// Production USPS v3 API environment (`https://apis.usps.com`).
  static final UspsEnvironment production = UspsEnvironment._(
    name: 'production',
    baseUri: Uri.parse('https://apis.usps.com'),
  );

  /// Testing Environment for Mailers / Sandbox (`https://apis-tem.usps.com`).
  static final UspsEnvironment sandbox = UspsEnvironment._(
    name: 'sandbox',
    baseUri: Uri.parse('https://apis-tem.usps.com'),
  );

  /// Human-readable environment name.
  final String name;

  /// Base URI for all USPS v3 REST endpoints.
  final Uri baseUri;

  const UspsEnvironment._({required this.name, required this.baseUri});

  /// Creates a custom USPS environment pointing to [baseUri].
  ///
  /// Throws an [ArgumentError] if [baseUri] does not have a valid `http` or
  /// `https` scheme and non-empty host.
  factory UspsEnvironment.custom(Uri baseUri, {String name = 'custom'}) {
    if ((baseUri.scheme != 'http' && baseUri.scheme != 'https') ||
        baseUri.host.isEmpty) {
      throw ArgumentError.value(
        baseUri,
        'baseUri',
        'Must be an absolute http or https URI with a non-empty host.',
      );
    }
    return UspsEnvironment._(name: name, baseUri: baseUri);
  }

  /// Resolves a relative API [path] and optional [queryParameters] against
  /// [baseUri].
  Uri resolve(String path, [Map<String, dynamic>? queryParameters]) {
    final normalizedBase = baseUri.path.endsWith('/')
        ? baseUri.path.substring(0, baseUri.path.length - 1)
        : baseUri.path;
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return baseUri.replace(
      path: '$normalizedBase$normalizedPath',
      queryParameters: queryParameters == null || queryParameters.isEmpty
          ? null
          : queryParameters.map(
              (key, value) => MapEntry(key, value?.toString() ?? ''),
            ),
    );
  }

  @override
  String toString() => 'UspsEnvironment($name, $baseUri)';
}
