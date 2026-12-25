import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils.dart';
import '../../models/complaint.dart';
import '../../models/provider_profile.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/session_menu.dart';
import 'admin_bookings_screen.dart';
import 'complaints_screen.dart';
import 'provider_approvals_screen.dart';
import 'services_management_screen.dart';

/// Admin home: counts + entry points to approvals, services,
/// bookings record, and complaints.
class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pending = state.providers
        .where((p) => p.approvalStatus == ApprovalStatus.pending)
        .length;
    final approved = state.providers
        .where((p) => p.approvalStatus == ApprovalStatus.approved)
        .length;
    final openComplaints =
        state.complaints.where((c) => c.status == ComplaintStatus.open).length;

    // Revenue from amountPaid on completed bookings (all providers).
    final monthly = state.monthlyRevenue();
    final maxRevenue = monthly.fold<int>(
      0,
      (max, m) => m.revenue > max ? m.revenue : max,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Panel'),
        actions: const [SessionMenuButton()],
      ),
      body: ListView(
        children: [
          const DemoModeBanner(),
          const SectionTitle('Overview'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              // Taller cells (was 1.7): the old ratio clipped the
              // title on narrow phones — "Bottom overflowed by
              // 9 pixels". Keep the card content small and flexible
              // so it can never overflow again.
              childAspectRatio: 1.45,
              children: [
                _CountCard(
                  title: 'Providers',
                  value: '$approved',
                  icon: Icons.handyman,
                ),
                _CountCard(
                  title: 'Pending approvals',
                  value: '$pending',
                  icon: Icons.hourglass_top,
                ),
                _CountCard(
                  title: 'Total bookings',
                  value: '${state.bookings.length}',
                  icon: Icons.receipt_long,
                ),
                _CountCard(
                  title: 'Open complaints',
                  value: '$openComplaints',
                  icon: Icons.report_problem,
                ),
              ],
            ),
          ),
          const SectionTitle('Revenue'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              color: const Color(0xFF0E7C5B),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total revenue (completed jobs, all providers)',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatRupees(state.adminTotalRevenue),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${state.completedBookings().length} completed bookings',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
                child: SizedBox(
                  height: 220,
                  child: BarChart(
                    BarChartData(
                      maxY: maxRevenue == 0 ? 100 : maxRevenue * 1.2,
                      gridData: const FlGridData(show: false),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 44,
                            getTitlesWidget: (value, meta) => Text(
                              '${(value / 1000).round()}k',
                              style: const TextStyle(fontSize: 10),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 || index >= monthly.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  monthly[index].month,
                                  style: const TextStyle(fontSize: 11),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      barGroups: [
                        for (var i = 0; i < monthly.length; i++)
                          BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: monthly[i].revenue.toDouble(),
                                color: const Color(0xFF0E7C5B),
                                width: 22,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SectionTitle('Manage'),
          _MenuTile(
            icon: Icons.verified_user,
            title: 'Provider Approvals',
            subtitle: 'Verify CNIC and approve or reject providers',
            badge: pending,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ProviderApprovalsScreen(),
              ),
            ),
          ),
          _MenuTile(
            icon: Icons.category,
            title: 'Services',
            subtitle: 'Add new service, activate or deactivate',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ServicesManagementScreen(),
              ),
            ),
          ),
          _MenuTile(
            icon: Icons.receipt_long,
            title: 'All Bookings',
            subtitle: 'Full record of who booked whom and the result',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AdminBookingsScreen()),
            ),
          ),
          _MenuTile(
            icon: Icons.report_problem,
            title: 'Complaints',
            subtitle: 'Read, reply and resolve customer complaints',
            badge: openComplaints,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const ComplaintsScreen())),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.title,
    required this.value,
    required this.icon,
  });

  final String title;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: const Color(0xFF0B7A5A), size: 24),
            const SizedBox(height: 6),
            Text(
              value,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Flexible(
              child: Text(
                title,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE6F2ED),
          child: Icon(icon, color: const Color(0xFF0E7C5B)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (badge > 0)
              CircleAvatar(
                radius: 12,
                backgroundColor: Colors.red,
                child: Text(
                  '$badge',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            const Icon(Icons.chevron_right),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
