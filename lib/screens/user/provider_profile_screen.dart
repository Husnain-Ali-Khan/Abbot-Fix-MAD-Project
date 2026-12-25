import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/map_placeholder.dart';
import '../../widgets/status_badge.dart';
import 'send_request_screen.dart';

/// Provider profile: description, experience, own price list,
/// shop map + directions, work photos, reviews, Send Request.
class ProviderProfileScreen extends StatelessWidget {
  const ProviderProfileScreen({super.key, required this.providerUid});

  final String providerUid;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final provider = state.providers.firstWhere((p) => p.uid == providerUid);
    final distance = state.distanceTo(provider);
    final charges = visitingCharges(distance);
    final reviews = state.reviewsFor(providerUid);
    final canRequest = provider.canReceiveRequest;

    return Scaffold(
      appBar: AppBar(title: Text(provider.name)),
      body: ListView(
        children: [
          const DemoModeBanner(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: const Color(0xFFE6F2ED),
                  child: Text(
                    provider.name.isEmpty ? '?' : provider.name[0],
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0E7C5B),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              provider.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const VerifiedChip(),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 17, color: Colors.amber),
                          const SizedBox(width: 4),
                          Text(
                            '${provider.ratingAvg.toStringAsFixed(1)} '
                            '(${provider.totalReviews} reviews) - '
                            '${provider.totalJobs} jobs done',
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${provider.area}, Abbottabad - '
                        '${formatDistance(distance)} away - '
                        '${provider.experienceYears} years experience',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 10),
                      StatusBadge(badge: provider.badge),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (provider.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(provider.description),
            ),
          const SectionTitle('Price list'),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final item in provider.priceList)
                  ListTile(
                    dense: true,
                    title: Text(item.name),
                    trailing: Text(
                      formatRupees(item.price),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                const Divider(height: 1),
                ListTile(
                  dense: true,
                  leading: const Icon(
                    Icons.directions_bike,
                    color: Color(0xFF0E7C5B),
                  ),
                  title: const Text('Visiting charges (one time)'),
                  subtitle: Text(
                    'Based on ${formatDistance(distance)} distance. '
                    'Work price is agreed face to face.',
                  ),
                  trailing: Text(
                    formatRupees(charges),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0E7C5B),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (provider.hasShop) ...[
            const SectionTitle('Shop'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  MapPlaceholder(
                    centerLat: provider.shopLat!,
                    centerLng: provider.shopLng!,
                    label: provider.shopName,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    provider.shopName!,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (provider.shopAddress != null) Text(provider.shopAddress!),
                  if (provider.openingTime != null)
                    Text(
                      'Open ${provider.openingTime} - ${provider.closingTime}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.directions),
                    label: const Text('Directions to Shop'),
                    onPressed: () => LocationService.instance.openDirections(
                      provider.shopLat!,
                      provider.shopLng!,
                      label: provider.shopName,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SectionTitle('Work photos'),
          SizedBox(
            height: 110,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 4,
              itemBuilder: (context, index) => Container(
                width: 140,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6F2ED),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.photo, color: Color(0xFF0E7C5B), size: 32),
                    SizedBox(height: 6),
                    Text('Work photo', style: TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
          const SectionTitle('Reviews'),
          if (reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('No reviews yet.'),
            )
          else
            for (final review in reviews)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Row(
                    children: [
                      Text(review.userName),
                      const SizedBox(width: 8),
                      const Icon(Icons.star, size: 15, color: Colors.amber),
                      Text(review.rating.toStringAsFixed(1)),
                    ],
                  ),
                  subtitle: Text(review.comment),
                ),
              ),
          const SizedBox(height: 90),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.send),
            label: Text(
              canRequest
                  ? 'Send Request - Visit ${formatRupees(charges)}'
                  : provider.badge == ProviderBadge.busy
                  ? 'Provider is Busy'
                  : 'Provider is Offline',
            ),
            onPressed: canRequest
                ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SendRequestScreen(providerUid: providerUid),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
