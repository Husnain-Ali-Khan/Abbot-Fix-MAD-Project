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

/// High-contrast style for the provider dashboard demo button.
/// Pinned explicitly (amber background, dark ink text/icon) so it can
/// never render white-on-white, whatever the surrounding theme does.
ButtonStyle get demoSimulateButtonStyle => ElevatedButton.styleFrom(
      backgroundColor: AppTheme.accent,
      foregroundColor: AppTheme.ink,
      disabledBackgroundColor: const Color(0xFFFDE68A),
      disabledForegroundColor: AppTheme.ink,
      iconColor: AppTheme.ink,
      disabledIconColor: AppTheme.ink,
      minimumSize: const Size.fromHeight(56),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
    );

/// One action in a Directions / Call / Chat row: icon ABOVE the
/// label, both perfectly centred, fixed equal height, dark text on
/// white with a border. (The old side-by-side icon+label buttons
/// looked misaligned when three of them shared one row.)
class CenteredActionButton extends StatelessWidget {
  const CenteredActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: AppTheme.ink,
          disabledBackgroundColor: AppTheme.background,
          disabledForegroundColor: const Color(0xFF475569),
          side: const BorderSide(color: AppTheme.primary, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: AppTheme.primaryDark),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Equal-width row of [CenteredActionButton]s with even gaps, so
/// Directions / Call / Chat (or Call / Chat) always line up.
class CenteredActionRow extends StatelessWidget {
  const CenteredActionRow({super.key, required this.actions});

  final List<CenteredActionButton> actions;

  @override
  Widget build(BuildContext context) {
    // The fixed height is REQUIRED, not cosmetic: these rows sit
    // inside a Card/Column in a ListView, where height is unbounded.
    // A stretch Row there tries to stretch its children to an
    // infinite height, layout throws, and the whole screen body
    // renders blank (Active Job + Track Provider, Dec 25 report).
    return SizedBox(
      height: 72,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: actions[i]),
          ],
        ],
      ),
    );
  }
}
