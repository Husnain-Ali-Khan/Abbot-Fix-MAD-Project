import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/constants.dart';
import '../core/utils.dart';

/// GPS location, distance, and opening Google Maps directions.
///
/// Directions open in the Google Maps app (free). Drawing the road
/// route inside AbbotFix needs the paid Directions API - future work.
class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  /// Whether the phone's location service (GPS) is switched on.
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  /// Current permission state, without prompting the user.
  Future<LocationPermission> permissionStatus() =>
      Geolocator.checkPermission();

  /// Opens the phone's location settings screen.
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// Opens this app's settings page (for "denied forever" permission).
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  /// Asks for location permission and returns the current position.
  /// Returns null if services are off or permission is denied -
  /// the UI then lets the user browse Abbottabad without sorting.
  Future<Position?> currentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  /// Live position stream used for provider tracking during a journey.
  /// Updates after every 10 metres of movement. Works while the
  /// provider app is open; background tracking is future work.
  Stream<Position> positionStream() {
    return Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    );
  }

  /// Estimated straight-line distance in km from the user to a point.
  double distanceKmTo(
    double userLat,
    double userLng,
    double? targetLat,
    double? targetLng,
  ) {
    if (targetLat == null || targetLng == null) return 0;
    return distanceKmBetween(userLat, userLng, targetLat, targetLng);
  }

  /// Default demo position: Abbottabad centre.
  ({double lat, double lng}) get demoPosition =>
      (lat: AppConstants.abbottabadLat, lng: AppConstants.abbottabadLng);

  /// Opens Google Maps with directions to [lat],[lng].
  /// Used for "Directions to Shop" and provider -> customer house.
  Future<bool> openDirections(double lat, double lng, {String? label}) {
    final query = label == null ? '$lat,$lng' : '$lat,$lng($label)';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination='
      '${Uri.encodeComponent(query)}',
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Opens the phone dialer. In-app voice calling (VoIP) is future work.
  Future<bool> callNumber(String phone) {
    return launchUrl(Uri.parse('tel:$phone'));
  }
}
