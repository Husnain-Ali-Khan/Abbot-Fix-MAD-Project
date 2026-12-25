import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Provider earnings: total revenue, monthly sales bar chart,
/// completed jobs record. Data comes from amountPaid on completed
/// bookings (demo data until Firebase is live).
class EarningsScreen extends StatelessWidget {
  const EarningsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProviderProfile;
    // Calculated from amountPaid on THIS provider's completed
    // bookings — completing a job updates this screen immediately.
    final monthly = state.monthlyRevenue(providerId: me.uid);
    final totalRevenue = state.providerEarnings(me.uid);
    final maxRevenue = monthly.fold<int>(
      0,
      (max, m) => m.revenue > max ? m.revenue : max,
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Earnings')),
      body: ListView(
        children: [
          const DemoModeBanner(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              color: const Color(0xFF0E7C5B),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total revenue (completed jobs)',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formatRupees(totalRevenue),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${state.completedBookings(providerId: me.uid).length} completed bookings in app record',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SectionTitle('Monthly sales'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 20, 12),
                child: SizedBox(
                  height: 240,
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
          const SectionTitle('Monthly record'),
          for (final month in monthly.reversed)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: ListTile(
                leading: const Icon(
                  Icons.calendar_month,
                  color: Color(0xFF0E7C5B),
                ),
                title: Text(month.month),
                trailing: Text(
                  formatRupees(month.revenue),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
