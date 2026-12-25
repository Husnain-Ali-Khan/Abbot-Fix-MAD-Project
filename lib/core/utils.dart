import 'dart:math' as math;

import 'constants.dart';

/// Visiting charges formula (locked flow):
/// minimum Rs. 300, then Rs. 100 per 500 metres, rounded UP.
///
/// Examples: 1.2 km -> Rs. 300, 2.3 km -> Rs. 500, 5 km -> Rs. 1,000.
int visitingCharges(double distanceKm) {
  if (distanceKm <= 0) return AppConstants.minVisitingCharges;
  final units = (distanceKm * 1000 / 500).ceil(); // number of 500 m units
  final byDistance = units * AppConstants.chargesPer500m;
  return math.max(AppConstants.minVisitingCharges, byDistance);
}

/// Straight-line (haversine) distance in kilometres.
/// Phone GPS does not give road distance, so the UI labels this
/// "estimated distance". Real road distance needs the paid
/// Google Directions/Distance Matrix API (future work).
double distanceKmBetween(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusKm = 6371.0;
  final dLat = _toRad(lat2 - lat1);
  final dLng = _toRad(lng2 - lng1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_toRad(lat1)) *
          math.cos(_toRad(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  return earthRadiusKm * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
}

double _toRad(double degrees) => degrees * math.pi / 180;

/// Rough arrival estimate in minutes.
/// Assumes ~25 km/h average inside Abbottabad plus 5 minutes to get ready.
/// The provider still confirms 15/20/30 minutes when accepting.
int estimatedArrivalMinutes(double distanceKm) {
  final travelMinutes = distanceKm / 25 * 60;
  return (travelMinutes + 5).ceil().clamp(5, 90);
}

/// "2.3 km" / "450 m"
String formatDistance(double distanceKm) {
  if (distanceKm < 1) return '${(distanceKm * 1000).round()} m';
  return '${distanceKm.toStringAsFixed(1)} km';
}

/// "Rs. 1,500"
String formatRupees(num amount) {
  final value = amount.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < value.length; i++) {
    if (i > 0 && (value.length - i) % 3 == 0) buffer.write(',');
    buffer.write(value[i]);
  }
  return 'Rs. $buffer';
}

/// "02:47" countdown text for the 3-minute request window.
String formatCountdown(Duration remaining) {
  final total = remaining.inSeconds.clamp(0, 3600);
  final m = (total ~/ 60).toString().padLeft(2, '0');
  final s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Normalises a Pakistani mobile number to +92 format for Firebase.
/// "03001234567" -> "+923001234567", "3001234567" -> "+923001234567".
String normalizePkPhone(String input) {
  var digits = input.replaceAll(RegExp(r'[^0-9+]'), '');
  if (digits.startsWith('+92')) return digits;
  if (digits.startsWith('92')) return '+$digits';
  if (digits.startsWith('0')) digits = digits.substring(1);
  return '+92$digits';
}

/// True if [phone] looks like a Pakistani mobile number.
bool isValidPkPhone(String phone) {
  final normalized = normalizePkPhone(phone);
  return RegExp(r'^\+923[0-9]{9}$').hasMatch(normalized);
}
