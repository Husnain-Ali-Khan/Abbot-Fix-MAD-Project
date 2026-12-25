import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../models/provider_profile.dart';
import '../../services/app_state.dart';
import '../../services/connectivity_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/session_menu.dart';
import '../../widgets/status_badge.dart';
import 'active_job_screen.dart';
import 'earnings_screen.dart';
import 'incoming_request_screen.dart';

/// Provider home: availability switch, presence/internet status,
/// today's summary, incoming request demo, earnings entry.
///
/// Status rules: switch ON + internet + in the app = Online;
/// switch ON + internet + app closed = Available; on a job or a
/// waiting request = Busy; switch OFF or no internet = Offline.
class ProviderDashboardScreen extends StatefulWidget {
  const ProviderDashboardScreen({super.key});

  @override
  State<ProviderDashboardScreen> createState() =>
      _ProviderDashboardScreenState();
}

class _ProviderDashboardScreenState extends State<ProviderDashboardScreen> {
  Timer? _heartbeatTimer;
  StreamSubscription<bool>? _connectivitySub;
  DateTime _lastHeartbeat = DateTime.now();
  bool? _hasInternet;

  /// Check device internet, then record presence: fresh heartbeat
  /// (in the app) + internet state. This is what makes the badge
  /// Online vs Offline while the dashboard is open.
  Future<void> _refreshPresence() async {
    final internet = await ConnectivityService.instance.hasInternet();
    if (!mounted) return;
    context.read<AppState>().heartbeatTick(hasInternet: internet);
    setState(() {
      _hasInternet = internet;
      _lastHeartbeat = DateTime.now();
    });
  }

  Future<void> _toggleAvailability(bool on) async {
    final internet = await ConnectivityService.instance.hasInternet();
    if (!mounted) return;
    context.read<AppState>().setMyAvailability(on, hasInternet: internet);
    setState(() => _hasInternet = internet);
  }

  @override
  void initState() {
    super.initState();
    // Presence heartbeat: while the app is open, update lastSeen
    // about every 30 seconds and re-check internet. Fresh heartbeat
    // + switch ON + internet = Online. Close the app with the
    // switch still ON and customers see Available instead.
    _refreshPresence();
    _heartbeatTimer = Timer.periodic(AppConstants.heartbeatInterval, (_) {
      if (!mounted) return;
      _refreshPresence();
    });
    _connectivitySub = ConnectivityService.instance.changes.listen((_) {
      if (!mounted) return;
      _refreshPresence();
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _connectivitySub?.cancel();
    super.dispose();
  }

  /// One-line meaning of my current badge, shown under it.
  String _statusMeaning(ProviderProfile me) {
    return switch (me.badge) {
      ProviderBadge.online =>
        'You are Online: switch ON, internet on, in the app. '
            'Customers can send you requests.',
      ProviderBadge.available =>
        'You are Available: switch ON and internet on, not in '
            'the app. Requests can still reach you.',
      ProviderBadge.busy => 'You are Busy: on a job or a request is waiting. '
          'New requests are paused.',
      ProviderBadge.offline => !me.hasInternet
          ? 'You are Offline: no internet. Turn internet on and '
              'keep the Availability switch ON.'
          : 'You are Offline: turn the Availability switch ON '
              'to receive requests.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProviderProfile;
    // Real earnings from this provider's completed bookings.
    final monthRevenue = state.earningsThisMonth(me.uid);
    final pendingRequest = state.pendingRequestFor(me.uid);
    final activeJob = state.activeJobFor(me.uid);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Provider Dashboard'),
        actions: const [SessionMenuButton()],
      ),
      body: ListView(
        children: [
          const DemoModeBanner(),
          if (me.approvalStatus != ApprovalStatus.approved)
            Container(
              width: double.infinity,
              color: const Color(0xFFFEF3C7),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                me.approvalStatus == ApprovalStatus.pending
                    ? 'Your profile is waiting for Admin approval. '
                        'You will appear in customer search after approval.'
                    : 'Your profile was rejected by Admin.',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          if (pendingRequest != null)
            Card(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              color: const Color(0xFF0E7C5B),
              child: ListTile(
                leading: const Icon(
                  Icons.notifications_active,
                  color: Colors.white,
                ),
                title: Text(
                  'New request from ${pendingRequest.userName}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  pendingRequest.problem.isEmpty
                      ? 'Tap to accept or reject (3 minutes)'
                      : pendingRequest.problem,
                  style: const TextStyle(color: Colors.white70),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: Colors.white,
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        IncomingRequestScreen(bookingId: pendingRequest.id),
                  ),
                ),
              ),
            ),
          if (activeJob != null)
            Card(
              margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: ListTile(
                leading: const Icon(
                  Icons.directions_bike,
                  color: Color(0xFF0E7C5B),
                ),
                title: Text(
                  'Active job: ${activeJob.userName}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(activeJob.status.label),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ActiveJobScreen(bookingId: activeJob.id),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Color(0xFFE6F2ED),
                  child: Icon(
                    Icons.handyman,
                    size: 30,
                    color: Color(0xFF0E7C5B),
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
                              me.name,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const VerifiedChip(),
                        ],
                      ),
                      Text(
                        '${state.serviceById(me.serviceId)?.name ?? me.serviceId} '
                        '- ${me.area} - ${me.ratingAvg.toStringAsFixed(1)} stars',
                        style: TextStyle(color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 8),
                      StatusBadge(badge: me.badge),
                      const SizedBox(height: 6),
                      Text(
                        _statusMeaning(me),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: SwitchListTile(
              title: const Text(
                'Availability',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
              subtitle: Text(
                me.availabilityOn
                    ? 'Switch ON: in the app = Online, app closed = '
                        'Available (internet must be on). '
                        'Auto-off after 4 hours if you forget.'
                    : 'Turn on when you are free to take work. '
                        'Switch OFF = Offline.',
              ),
              value: me.availabilityOn,
              activeThumbColor: const Color(0xFF16A34A),
              onChanged: me.approvalStatus == ApprovalStatus.approved
                  ? _toggleAvailability
                  : null,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: (_hasInternet ?? me.hasInternet)
                        ? const Color(0xFF16A34A)
                        : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${(_hasInternet ?? me.hasInternet) ? 'Internet on' : 'No internet'}'
                    ' - in the app, last heartbeat '
                    '${_lastHeartbeat.hour.toString().padLeft(2, '0')}:'
                    '${_lastHeartbeat.minute.toString().padLeft(2, '0')}:'
                    '${_lastHeartbeat.second.toString().padLeft(2, '0')}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: Colors.black54,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SectionTitle('Your record'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _StatCard(
                  title: 'Total jobs',
                  value: '${me.totalJobs}',
                  icon: Icons.work,
                ),
                const SizedBox(width: 10),
                _StatCard(
                  title: 'Rating',
                  value: me.ratingAvg.toStringAsFixed(1),
                  icon: Icons.star,
                ),
                const SizedBox(width: 10),
                _StatCard(
                  title: 'This month',
                  value: formatRupees(monthRevenue),
                  icon: Icons.payments,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Explicit amber + dark-ink style: this button was
                // rendering white-on-white for the user, so its
                // colours are pinned here, not left to the theme.
                ElevatedButton(
                  style: demoSimulateButtonStyle,
                  onPressed: () {
                    final booking = state.simulateIncomingRequest();
                    if (booking == null) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            IncomingRequestScreen(bookingId: booking.id),
                      ),
                    );
                  },
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_active),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Demo: Simulate Request',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.bar_chart),
                  label: const Text('Earnings and Monthly Sales Chart'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const EarningsScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library),
                  label: const Text('Edit Profile and Work Photos'),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Profile editing connects with Firestore '
                          'and Storage.',
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            children: [
              Icon(icon, color: const Color(0xFF0E7C5B)),
              const SizedBox(height: 8),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: Colors.black54),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
