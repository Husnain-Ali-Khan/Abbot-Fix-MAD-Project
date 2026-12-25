import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/map_placeholder.dart';
import '../../widgets/provider_card.dart';
import '../../widgets/status_badge.dart';
import 'provider_profile_screen.dart';

/// Nearest providers of one service — or of a fuzzy text query:
/// Available first, then nearest (when location is on), then best
/// rated. List view and shop-pin map view.
///
/// Location gate: results are distance-sorted only when location is
/// on. When it is off, a banner asks the user to turn it on (with a
/// button that opens location settings) and results fall back to
/// rating order.
class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({
    super.key,
    this.serviceId,
    this.serviceName,
    this.query,
  }) : assert(
          serviceId != null || query != null,
          'SearchResultsScreen needs a serviceId or a query',
        );

  final String? serviceId;
  final String? serviceName;

  /// Free-text (possibly misspelled) query, e.g. "barbr".
  final String? query;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  bool _showMap = false;
  ProviderBadge? _badgeFilter;
  bool _turningOnLocation = false;

  bool get _isQueryMode => widget.query != null;

  String get _title => _isQueryMode
      ? 'Results for "${widget.query}"'
      : '${widget.serviceName ?? 'Providers'} near you';

  Future<void> _turnOnLocation() async {
    setState(() => _turningOnLocation = true);
    await LocationService.instance.openLocationSettings();
    final position = await LocationService.instance.currentPosition();
    if (!mounted) return;
    setState(() => _turningOnLocation = false);
    if (position != null) {
      context.read<AppState>().setUserLocation(
            position.latitude,
            position.longitude,
          );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Location on — results sorted by distance.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    var providers = _isQueryMode
        ? state.providersMatching(widget.query!)
        : state.providersForService(
            widget.serviceId!,
            sortByDistance: state.locationGranted,
          );
    if (_badgeFilter != null) {
      providers = providers.where((p) => p.badge == _badgeFilter).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          IconButton(
            icon: Icon(_showMap ? Icons.list : Icons.map),
            tooltip: _showMap ? 'List view' : 'Map view (shops)',
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
        ],
      ),
      body: Column(
        children: [
          const DemoModeBanner(),
          if (!state.locationGranted)
            Container(
              width: double.infinity,
              color: const Color(0xFFEFF6FF),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Location is off, so results are sorted by rating, '
                      'not distance. Turn on location for exact nearest '
                      'results.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _turningOnLocation
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: _turnOnLocation,
                          child: const Text('Turn on location'),
                        ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _badgeFilter == null,
                  onSelected: (_) => setState(() => _badgeFilter = null),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Online'),
                  selected: _badgeFilter == ProviderBadge.online,
                  onSelected: (_) =>
                      setState(() => _badgeFilter = ProviderBadge.online),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Available'),
                  selected: _badgeFilter == ProviderBadge.available,
                  onSelected: (_) =>
                      setState(() => _badgeFilter = ProviderBadge.available),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Busy'),
                  selected: _badgeFilter == ProviderBadge.busy,
                  onSelected: (_) =>
                      setState(() => _badgeFilter = ProviderBadge.busy),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: BadgeLegend(),
          ),
          Expanded(
            child: providers.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _isQueryMode
                            ? 'No providers matched "${widget.query}". '
                                'Try another spelling.'
                            : 'No providers found for this service yet.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : _showMap
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          MapPlaceholder(
                            centerLat: state.userLat,
                            centerLng: state.userLng,
                            height: 320,
                            label: _isQueryMode
                                ? 'Matching shops'
                                : '${widget.serviceName} shops',
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Shop pins appear here on the real map. '
                            'Tap a provider below for profile and '
                            'directions to his shop.',
                            style: TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 12),
                          for (final provider in providers)
                            ProviderCard(
                              provider: provider,
                              distanceKm: state.distanceTo(provider),
                              onTap: () => _openProfile(provider.uid),
                            ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 16),
                        itemCount: providers.length,
                        itemBuilder: (context, index) {
                          final provider = providers[index];
                          return ProviderCard(
                            provider: provider,
                            distanceKm: state.distanceTo(provider),
                            onTap: () => _openProfile(provider.uid),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }

  void _openProfile(String providerUid) {
    pushWithLoading(
      context,
      ProviderProfileScreen(providerUid: providerUid),
      label: 'Opening provider profile...',
    );
  }
}
