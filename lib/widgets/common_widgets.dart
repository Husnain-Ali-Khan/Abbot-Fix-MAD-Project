import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../screens/user/tracking_screen.dart';
import '../services/app_state.dart';
import 'loading_overlay.dart';

/// Yellow strip shown while Firebase is not configured yet, so nobody
/// mistakes demo data for live data during testing or viva.
class DemoModeBanner extends StatelessWidget {
  const DemoModeBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final isDemo = context.watch<AppState>().isDemoMode;
    if (!isDemo) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: const Color(0xFFFEF3C7),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: const Row(
        children: [
          Icon(Icons.info_outline, size: 16, color: Color(0xFF92400E)),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Demo mode: sample data. Connect Firebase to go live '
              '(see README).',
              style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Track Provider" button shown once a provider has accepted, so the
/// customer can open the live in-app map at any time.
class TrackProviderButton extends StatelessWidget {
  const TrackProviderButton({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.location_on),
      label: const Text('Track Provider'),
      onPressed: () => pushWithLoading(
        context,
        TrackingScreen(bookingId: bookingId),
        label: 'Opening live tracking...',
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontSize: 18,
          color: AppTheme.ink,
        ),
      ),
    );
  }
}

/// Tappable 1-5 star rating input for the review screen.
class StarRatingInput extends StatelessWidget {
  const StarRatingInput({
    super.key,
    required this.rating,
    required this.onChanged,
  });

  final double rating;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(5, (i) {
        final starValue = i + 1.0;
        return IconButton(
          iconSize: 40,
          icon: Icon(
            rating >= starValue ? Icons.star : Icons.star_border,
            color: Colors.amber,
          ),
          onPressed: () => onChanged(starValue),
        );
      }),
    );
  }
}

/// Maps the icon name stored in Firestore to a Material icon.
IconData serviceIcon(String iconName) {
  return switch (iconName) {
    'content_cut' => Icons.content_cut,
    'plumbing' => Icons.plumbing,
    'electrical_services' => Icons.electrical_services,
    'carpenter' => Icons.carpenter,
    'format_paint' => Icons.format_paint,
    'ac_unit' => Icons.ac_unit,
    'cleaning_services' => Icons.cleaning_services,
    'school' => Icons.school,
    'directions_car' => Icons.directions_car,
    'local_shipping' => Icons.local_shipping,
    _ => Icons.build,
  };
}
