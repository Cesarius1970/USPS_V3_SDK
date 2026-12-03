/// Internal JSON parsing and serialization helpers for `usps_v3_sdk`.
library;

/// Returns [value] as a `Map<String, dynamic>`, or `null` if it is not a map.
Map<String, dynamic>? asJsonMap(Object? value) =>
    value is Map<String, dynamic> ? value : null;

/// Returns [value] as a `List<dynamic>`, or an empty list if not a list.
List<dynamic> asJsonList(Object? value) =>
    value is List<dynamic> ? value : const <dynamic>[];

/// Converts [value] (`num` or numeric `String`) to `double?`.
double? asDouble(Object? value) => switch (value) {
      double v => v,
      int v => v.toDouble(),
      String v => double.tryParse(v),
      _ => null,
    };

/// Converts [value] (`num` or numeric `String`) to `int?`.
int? asInt(Object? value) => switch (value) {
      int v => v,
      num v => v.toInt(),
      String v => int.tryParse(v),
      _ => null,
    };

/// Converts [value] (`bool` or `'Y'`/`'N'`/`'true'`/`'false'`) to `bool?`.
bool? asBool(Object? value) => switch (value) {
      bool v => v,
      String v => switch (v.trim().toUpperCase()) {
          'Y' || 'YES' || 'TRUE' || '1' => true,
          'N' || 'NO' || 'FALSE' || '0' => false,
          _ => null,
        },
      _ => null,
    };

/// Returns a copy of [map] without `null` values.
Map<String, dynamic> stripNulls(Map<String, dynamic> map) {
  final result = <String, dynamic>{};
  for (final entry in map.entries) {
    if (entry.value != null) {
      result[entry.key] = entry.value;
    }
  }
  return result;
}

/// Parses an ISO-8601 timestamp string into a UTC [DateTime], or `null` if
/// absent or invalid.
DateTime? parseUtcDateTime(Object? value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final parsed = DateTime.tryParse(trimmed);
  return parsed?.toUtc();
}
