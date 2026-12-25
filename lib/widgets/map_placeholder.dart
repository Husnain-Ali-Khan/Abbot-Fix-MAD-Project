import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../core/constants.dart';
import '../core/theme.dart';

/// Map area used for shop location and live tracking.
///
/// When [AppConstants.googleMapsConfigured] is false (no API key yet)
/// this shows a clear placeholder with pins drawn by hand, so the app
/// still demos well. After adding a real Google Maps API key and
/// flipping that constant to true, the real GoogleMap renders with
/// the same markers - no other code change needed.
class MapPlaceholder extends StatelessWidget {
  const MapPlaceholder({
    super.key,
    required this.centerLat,
    required this.centerLng,
    this.providerLat,
    this.providerLng,
    this.height = 240,
    this.label,
  });

  final double centerLat;
  final double centerLng;

  /// Moving provider position during live tracking.
  final double? providerLat;
  final double? providerLng;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    if (AppConstants.googleMapsConfigured) {
      return SizedBox(
        height: height,
        child: GoogleMap(
          initialCameraPosition: CameraPosition(
            target: LatLng(centerLat, centerLng),
            zoom: 14,
          ),
          markers: {
            Marker(
              markerId: const MarkerId('destination'),
              position: LatLng(centerLat, centerLng),
              infoWindow: InfoWindow(title: label ?? 'Destination'),
            ),
            if (providerLat != null && providerLng != null)
              Marker(
                markerId: const MarkerId('provider'),
                position: LatLng(providerLat!, providerLng!),
                infoWindow: const InfoWindow(title: 'Provider'),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
              ),
          },
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
        ),
      );
    }

    // Placeholder map: light grid + pins. Clearly marked as demo.
    // The provider pin moves across the placeholder as his position
    // changes, so demo tracking visibly shows him coming closer.
    final providerDx = providerLat == null || providerLng == null
        ? 0.0
        : ((providerLng! - centerLng) / 0.05).clamp(-1.0, 1.0);
    final providerDy = providerLat == null || providerLng == null
        ? 0.0
        : ((centerLat - providerLat!) / 0.05).clamp(-1.0, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final pinLeft =
            constraints.maxWidth * (0.5 + providerDx * 0.38) - 15;
        final pinTop =
            constraints.maxHeight * (0.5 + providerDy * 0.38) - 30;
        return Container(
          height: height,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F0E9),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFC8D8CC)),
          ),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _GridPainter())),
              const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 44,
                      color: AppTheme.danger,
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Map placeholder (demo mode)',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Text(
                        'Add a Google Maps API key to show the real map here. '
                        'Directions button already opens Google Maps.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ),
                  ],
                ),
              ),
              if (providerLat != null)
                Positioned(
                  left: pinLeft,
                  top: pinTop,
                  child: const Column(
                    children: [
                      Icon(
                        Icons.directions_bike,
                        size: 30,
                        color: AppTheme.primary,
                      ),
                      Text('Provider', style: TextStyle(fontSize: 11)),
                    ],
                  ),
                ),
              if (label != null)
                Positioned(
                  left: 12,
                  top: 12,
                  child: Chip(
                    avatar: const Icon(Icons.store, size: 16),
                    label: Text(label!),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 6;
    // Fake roads.
    canvas.drawLine(
      Offset(0, size.height * 0.35),
      Offset(size.width, size.height * 0.3),
      paint,
    );
    canvas.drawLine(
      Offset(0, size.height * 0.75),
      Offset(size.width, size.height * 0.8),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.3, 0),
      Offset(size.width * 0.38, size.height),
      paint,
    );
    canvas.drawLine(
      Offset(size.width * 0.72, 0),
      Offset(size.width * 0.66, size.height),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
