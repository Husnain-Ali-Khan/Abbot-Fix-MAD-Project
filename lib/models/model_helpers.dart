/// Small parsing helpers shared by all models.
///
/// Firestore returns Timestamps and GeoPoints, demo data uses plain
/// Dart values. These helpers accept both so the same model works in
/// demo mode and with real Firebase.
DateTime? parseDate(dynamic value) {
  if (value == null) return null;
  if (value is DateTime) return value;
  // Firestore Timestamp has a toDate() method.
  try {
    final result = value.toDate();
    if (result is DateTime) return result;
  } catch (_) {
    // Not a Timestamp - fall through.
  }
  if (value is String) return DateTime.tryParse(value);
  if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
  return null;
}

double parseDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

int parseInt(dynamic value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

/// Reads latitude/longitude from a Firestore GeoPoint or a plain map.
({double lat, double lng})? parseLatLng(dynamic value) {
  if (value == null) return null;
  if (value is Map) {
    return (
      lat: parseDouble(value['lat'] ?? value['latitude']),
      lng: parseDouble(value['lng'] ?? value['longitude']),
    );
  }
  try {
    return (
      lat: parseDouble(value.latitude),
      lng: parseDouble(value.longitude),
    );
  } catch (_) {
    return null;
  }
}
