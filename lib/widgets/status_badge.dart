import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/theme.dart';

/// Green Online / blue Available / orange Busy / grey Offline badge.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.badge});

  final ProviderBadge badge;

  @override
  Widget build(BuildContext context) {
    final color = switch (badge) {
      ProviderBadge.online => AppTheme.online,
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

/// One-line-each explanation of the Online / Available / Busy /
/// Offline rules, shown under the search filters so customers (and
/// teachers in a viva) can see exactly what each badge means.
///
/// Rules (ProviderProfile.badge): Online = switch ON + internet +
/// currently in the app. Available = switch ON + internet, not in
/// the app — request still reaches him (push in real mode). Both can
/// receive requests. Busy = on a job or a request is waiting
/// (3 minutes). Offline = switch off/expired, no internet, or not
/// approved/blocked.
class BadgeLegend extends StatelessWidget {
  const BadgeLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LegendLine(
            color: AppTheme.online,
            text: 'Online — switch ON, internet on, in the app now. '
                'Can receive your request.',
          ),
          SizedBox(height: 4),
          _LegendLine(
            color: AppTheme.available,
            text: 'Available — switch ON and internet on, not in '
                'the app. Can still receive your request.',
          ),
          SizedBox(height: 4),
          _LegendLine(
            color: AppTheme.busy,
            text: 'Busy — already on a job, or a request is waiting '
                'for his reply (3 minutes).',
          ),
          SizedBox(height: 4),
          _LegendLine(
            color: AppTheme.offline,
            text: 'Offline — switch OFF/expired, no internet, or not '
                'approved yet. Cannot receive requests.',
          ),
        ],
      ),
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: AppTheme.ink),
          ),
        ),
      ],
    );
  }
}
