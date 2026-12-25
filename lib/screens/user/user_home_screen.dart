import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/fuzzy_search.dart';
import '../../core/theme.dart';
import '../../models/service_category.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/session_menu.dart';
import 'my_bookings_screen.dart';
import 'search_results_screen.dart';

/// Customer home: greeting, search bar, service categories.
/// Location is asked when the user searches (locked flow), not at login.
class UserHomeScreen extends StatefulWidget {
  const UserHomeScreen({super.key});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen> {
  final _searchController = TextEditingController();
  bool _locating = false;
  List<ServiceCategory> _suggestions = [];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Location gate: if GPS is off (or permission denied), ask the
  /// user to turn location on BEFORE showing results, with a button
  /// that opens the phone's location settings. Returns true when
  /// results may be shown (location on, or the user chose to go on
  /// without it).
  Future<bool> _ensureLocation() async {
    final service = LocationService.instance;
    final enabled = await service.isServiceEnabled();
    final permission = await service.permissionStatus();
    if (enabled &&
        permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever) {
      return true;
    }
    if (!mounted) return false;
    final choice = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Turn on location'),
        content: Text(
          !enabled
              ? 'Location is off, so AbbotFix cannot sort providers '
                  'by distance. Please turn location on for the '
                  'nearest results.'
              : 'Location permission is needed to sort providers by '
                  'distance. Please allow location for the nearest '
                  'results.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Continue without location'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.location_on, size: 18),
            label: Text(
              permission == LocationPermission.deniedForever
                  ? 'Open App Settings'
                  : 'Open Location Settings',
            ),
            onPressed: () async {
              Navigator.of(dialogContext).pop(true);
              if (permission == LocationPermission.deniedForever) {
                await service.openAppSettings();
              } else {
                await service.openLocationSettings();
              }
            },
          ),
        ],
      ),
    );
    // "Open Settings" was tapped: settings are now open on the phone.
    // Proceed — currentPosition() re-checks and returns null if the
    // user still left location off, and results fall back to
    // rating order with a banner. The user does not have to tap
    // search a second time.
    if (choice == true) return true;
    // "Continue without location": show results sorted by rating.
    return choice == false;
  }

  /// Ask for GPS (after the location gate), then open results.
  Future<void> _openResults(String serviceId, String serviceName) async {
    if (!await _ensureLocation()) return;
    setState(() => _locating = true);
    final position = await LocationService.instance.currentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (position != null) {
      context.read<AppState>().setUserLocation(
            position.latitude,
            position.longitude,
          );
    }
    await pushWithLoading(
      context,
      SearchResultsScreen(serviceId: serviceId, serviceName: serviceName),
      label: 'Finding $serviceName near you...',
    );
  }

  /// Typo-tolerant search: "barbr", "plumbr", "electrition" all work.
  void _search(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    final services = context.read<AppState>().services;
    final matches = searchServices(q, services);
    if (matches.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('No service found for "$query". Try another spelling.')),
      );
      return;
    }
    if (matches.length == 1) {
      _openResults(matches.first.service.id, matches.first.service.name);
      return;
    }
    // Several close matches: show them all, ranked by relevance,
    // with distance sorting once location is on.
    _openQueryResults(q);
  }

  Future<void> _openQueryResults(String query) async {
    if (!await _ensureLocation()) return;
    setState(() => _locating = true);
    final position = await LocationService.instance.currentPosition();
    if (!mounted) return;
    setState(() => _locating = false);
    if (position != null) {
      context.read<AppState>().setUserLocation(
            position.latitude,
            position.longitude,
          );
    }
    await pushWithLoading(
      context,
      SearchResultsScreen(query: query),
      label: 'Searching for "$query"...',
    );
  }

  void _onSearchChanged(String value) {
    final q = value.trim();
    if (q.isEmpty) {
      setState(() => _suggestions = []);
      return;
    }
    final matches = searchServices(
      q,
      context.read<AppState>().services,
    ).take(4).map((m) => m.service).toList();
    setState(() => _suggestions = matches);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final activeServices = state.services.where((s) => s.isActive).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AbbotFix'),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long),
            tooltip: 'My bookings',
            onPressed: () => pushWithLoading(
              context,
              const MyBookingsScreen(),
              label: 'Opening your bookings...',
            ),
          ),
          const SessionMenuButton(),
        ],
      ),
      body: Column(
        children: [
          const DemoModeBanner(),
          Expanded(
            child: ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                  child: Text(
                    'Assalam-o-Alaikum, ${state.userName.isEmpty ? 'there' : state.userName}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Which service do you need in Abbottabad today?',
                    style: TextStyle(color: Colors.black54),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onSubmitted: _search,
                    decoration: InputDecoration(
                      hintText: 'Search barber, plumber, electrician...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _locating
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              icon: const Icon(Icons.my_location),
                              tooltip: 'Search with my location',
                              onPressed: () => _search(_searchController.text),
                            ),
                    ),
                  ),
                ),
                if (_suggestions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final service in _suggestions)
                          ActionChip(
                            label: Text(service.name),
                            avatar: Icon(
                              serviceIcon(service.iconName),
                              size: 16,
                              color: AppTheme.primary,
                            ),
                            onPressed: () {
                              _searchController.text = service.name;
                              setState(() => _suggestions = []);
                              _openResults(service.id, service.name);
                            },
                          ),
                      ],
                    ),
                  ),
                const SectionTitle('Services'),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.82,
                  ),
                  itemCount: activeServices.length,
                  itemBuilder: (context, index) {
                    final service = activeServices[index];
                    return InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _openResults(service.id, service.name),
                      child: Column(
                        children: [
                          Container(
                            height: 58,
                            width: 58,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  Color(0xFF0B7A5A),
                                  Color(0xFF14B8A6),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: AppTheme.primary.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Icon(
                              serviceIcon(service.iconName),
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            service.name,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
