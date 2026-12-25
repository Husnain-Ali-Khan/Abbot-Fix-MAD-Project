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
    this.showRoute = false,
    this.providerLabel = 'Provider',
  });

  final double centerLat;
  final double centerLng;

  /// Moving provider position during live tracking.
  final double? providerLat;
  final double? providerLng;
  final double height;
  final String? label;

  /// Draw a straight route line from the provider pin to the centre
  /// (destination) pin. Straight-line/demo until the Directions API
  /// is connected in real mode; on the real GoogleMap this is a
  /// polyline, on the placeholder a painted line.
  final bool showRoute;
  final String providerLabel;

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
                infoWindow: InfoWindow(title: providerLabel),
                icon: BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen,
                ),
              ),
          },
          polylines: {
            if (showRoute && providerLat != null && providerLng != null)
              Polyline(
                polylineId: const PolylineId('route'),
                points: [
                  LatLng(providerLat!, providerLng!),
                  LatLng(centerLat, centerLng),
                ],
                color: AppTheme.primary,
                width: 5,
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
        // Use the fixed [height], NOT constraints.maxHeight: inside a
        // ListView maxHeight is infinite, which put the provider pin
        // at top = infinity (invisible / broken layout).
        final mapWidth =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 320.0;
        final pinLeft = (mapWidth * (0.5 + providerDx * 0.38) - 15)
            .clamp(4.0, mapWidth - 44)
            .toDouble();
        final pinTop = (height * (0.5 + providerDy * 0.38) - 30)
            .clamp(4.0, height - 54)
            .toDouble();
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
              Positioned.fill(
                child: CustomPaint(
                  painter: _GridPainter(
                    routeDx:
                        showRoute && providerLat != null ? providerDx : null,
                    routeDy:
                        showRoute && providerLat != null ? providerDy : null,
                  ),
                ),
              ),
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
                        'Route line is straight-line in demo mode.',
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
                  child: Column(
                    children: [
                      const Icon(
                        Icons.directions_bike,
                        size: 30,
                        color: AppTheme.primary,
                      ),
                      Text(
                        providerLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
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
  const _GridPainter({this.routeDx, this.routeDy});

  /// Provider pin offset (-1..1) when a route line should be drawn
  /// from that pin to the centre destination pin.
  final double? routeDx;
  final double? routeDy;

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
    // Route line: provider pin -> destination (centre) pin.
    if (routeDx != null && routeDy != null) {
      final from = Offset(
        size.width * (0.5 + routeDx! * 0.38),
        size.height * (0.5 + routeDy! * 0.38),
      );
      final to = Offset(size.width / 2, size.height / 2);
      final routePaint = Paint()
        ..color = AppTheme.primary
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      // Simple dashed effect so it reads as a route, not a road.
      const dash = 10.0;
      const gap = 7.0;
      final total = (to - from).distance;
      if (total > 0) {
        final step = (to - from) / total;
        var travelled = 0.0;
        while (travelled < total) {
          final end = (travelled + dash).clamp(0, total).toDouble();
          canvas.drawLine(
            from + step * travelled,
            from + step * end,
            routePaint,
          );
          travelled = end + gap;
        }
      }
      canvas.drawCircle(from, 5, Paint()..color = AppTheme.primary);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.routeDx != routeDx || oldDelegate.routeDy != routeDy;
}
