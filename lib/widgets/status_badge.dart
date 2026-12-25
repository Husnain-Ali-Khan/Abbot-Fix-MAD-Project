import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';

/// Green Available Now / orange Busy / grey Offline badge.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.badge});

  final ProviderBadge badge;

  @override
  Widget build(BuildContext context) {
    final color = switch (badge) {
      ProviderBadge.available => AppTheme.available,
      ProviderBadge.busy => AppTheme.busy,
      ProviderBadge.offline => AppTheme.offline,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            badge.label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Small "Verified" chip shown after Admin CNIC approval.
class VerifiedChip extends StatelessWidget {
  const VerifiedChip({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.verified, size: 16, color: AppTheme.primary),
        SizedBox(width: 4),
        Text(
          'Verified',
          style: TextStyle(
            color: AppTheme.primary,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
