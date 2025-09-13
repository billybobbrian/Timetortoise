import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../services/stats_data_manager.dart';
import '../l10n/app_localizations.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  @override
  Widget build(BuildContext context) {
    final statsManager = Provider.of<StatsDataManager>(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(14.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Streak Record
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.orange.withOpacity(0.1),
                        Colors.orange.withOpacity(0.05),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.local_fire_department,
                          color: Colors.orange, size: 28),
                      SizedBox(width: 12),
                      Text(
                        AppLocalizations.of(context)!
                            .streak(statsManager.streakDays),
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Daily ScreenTime Average
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            AppLocalizations.of(context)!
                                .dailyScreenTimeAverage,
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w600),
                          ),
                        ),
                        Consumer<StatsDataManager>(
                          builder: (context, statsManager, child) {
                            return IconButton(
                              icon: Icon(
                                statsManager.isLoading
                                    ? Icons.hourglass_empty
                                    : Icons.refresh,
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.white
                                    : Colors.grey[700],
                              ),
                              onPressed: statsManager.isLoading
                                  ? null
                                  : () => statsManager.refreshData(
                                      localizations:
                                          AppLocalizations.of(context)!),
                              tooltip: 'Refresh stats',
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.blue.withOpacity(0.1),
                            Colors.blue.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          statsManager.isLoading
                              ? const Text('Loading...',
                                  style: TextStyle(
                                      fontSize: 32, color: Colors.grey))
                              : statsManager.error != null
                                  ? Text('Error',
                                      style: TextStyle(
                                          fontSize: 32, color: Colors.red))
                                  : Text(
                                      statsManager.dailyAverageMinutes == null
                                          ? '--'
                                          : _formatMinutes(statsManager
                                              .dailyAverageMinutes!),
                                      style: const TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.blue),
                                      textAlign: TextAlign.center,
                                    ),
                          if (statsManager.percentChange != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              (statsManager.percentChange! > 0
                                  ? AppLocalizations.of(context)!
                                      .upFromLastWeek(statsManager
                                          .percentChange!
                                          .abs()
                                          .toStringAsFixed(1))
                                  : AppLocalizations.of(context)!
                                      .downFromLastWeek(statsManager
                                          .percentChange!
                                          .abs()
                                          .toStringAsFixed(1))),
                              style: TextStyle(
                                fontSize: 12,
                                color: statsManager.percentChange! > 0
                                    ? Colors.red
                                    : Colors.green,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // Frequently Used Apps
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.frequentlyUsedApps,
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.green.withOpacity(0.1),
                            Colors.green.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: statsManager.isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  ...statsManager.topApps.map((app) => Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        child: Column(
                                          children: [
                                            app['iconBytes'] != null
                                                ? Image.memory(app['iconBytes'],
                                                    width: 34, height: 34)
                                                : const Icon(Icons.apps,
                                                    size: 34),
                                            const SizedBox(height: 4),
                                            Text(
                                              _formatMinutes(app['minutes']),
                                              style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.grey),
                                            ),
                                          ],
                                        ),
                                      )),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // Weekly Overview
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.weeklyOverview,
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.purple.withOpacity(0.1),
                            Colors.purple.withOpacity(0.05),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          statsManager.isLoading ||
                                  statsManager.weeklyData.isEmpty
                              ? const SizedBox(
                                  height: 150,
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.bar_chart,
                                            size: 48, color: Colors.grey),
                                        SizedBox(height: 8),
                                        Text('No data available',
                                            style: TextStyle(
                                                fontSize: 16,
                                                color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                )
                              : SizedBox(
                                  height: 150,
                                  child: BarChart(
                                    BarChartData(
                                      alignment: BarChartAlignment.spaceAround,
                                      maxY: _getMaxYValue(
                                          statsManager.weeklyData),
                                      barTouchData:
                                          BarTouchData(enabled: false),
                                      titlesData: FlTitlesData(
                                        show: true,
                                        rightTitles: AxisTitles(
                                          sideTitles:
                                              SideTitles(showTitles: false),
                                        ),
                                        topTitles: AxisTitles(
                                          sideTitles:
                                              SideTitles(showTitles: false),
                                        ),
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            getTitlesWidget: (value, meta) {
                                              if (value.toInt() >= 0 &&
                                                  value.toInt() <
                                                      statsManager
                                                          .weeklyData.length) {
                                                return Text(
                                                  statsManager.weeklyData[
                                                      value.toInt()]['day'],
                                                  style: const TextStyle(
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w500),
                                                );
                                              }
                                              return const Text('');
                                            },
                                          ),
                                        ),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 32,
                                            interval: 1.0,
                                            getTitlesWidget: (value, meta) {
                                              return Text(
                                                '${value.toInt()}h',
                                                style: const TextStyle(
                                                    fontSize: 10,
                                                    fontWeight:
                                                        FontWeight.w500),
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      borderData: FlBorderData(show: false),
                                      barGroups: _buildBarGroups(
                                          statsManager.weeklyData,
                                          statsManager.categoryColors),
                                    ),
                                  ),
                                ),
                          const SizedBox(height: 8),
                          // Legend
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: statsManager.categoryColors.entries
                                .map((entry) {
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: entry.value,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    entry.key,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),

                // Milestones
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.milestones,
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        final streak = Provider.of<StatsDataManager>(context,
                                listen: false)
                            .streakDays;
                        _showMilestonesDialog(context, streak);
                      },
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                            vertical: 10, horizontal: 12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.amber.withOpacity(0.1),
                              Colors.amber.withOpacity(0.05),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppLocalizations.of(context)!.noMilestonesYet,
                              style: TextStyle(
                                  fontSize: 16, color: Colors.grey[700]),
                            ),
                            Row(
                              children: const [
                                Icon(Icons.local_fire_department,
                                    color: Colors.deepOrange),
                                SizedBox(width: 6),
                                Icon(Icons.arrow_forward_ios, size: 16),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 6),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatMinutes(int minutes) {
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h > 0) {
      return '${h}h ${m}m';
    } else {
      return '${m}m';
    }
  }

  double _getMaxYValue(List<Map<String, dynamic>> weeklyData) {
    if (weeklyData.isEmpty) return 8.0;

    double maxValue = 0.0;
    for (var dayData in weeklyData) {
      final usage = dayData['usage'] as Map<String, double>;
      double dayTotal = usage.values.fold(0.0, (sum, hours) => sum + hours);
      if (dayTotal > maxValue) {
        maxValue = dayTotal;
      }
    }

    // Round up to the nearest hour, with a minimum of 2 hours
    return (maxValue.ceil() + 1).toDouble().clamp(2.0, 12.0);
  }

  List<BarChartGroupData> _buildBarGroups(List<Map<String, dynamic>> weeklyData,
      Map<String, Color> categoryColors) {
    return weeklyData.asMap().entries.map((entry) {
      final index = entry.key;
      final dayData = entry.value;
      final usage = dayData['usage'] as Map<String, double>;

      // Create stacked bar items
      final rodStackItems = usage.entries.map((usageEntry) {
        final category = usageEntry.key;
        final hours = usageEntry.value;
        final color = categoryColors[category] ?? Colors.grey;

        // Calculate position for stacking
        double fromY = 0;
        for (var cat in categoryColors.keys) {
          if (cat == category) break;
          fromY += usage[cat] ?? 0;
        }

        return BarChartRodStackItem(
          fromY,
          fromY + hours,
          color,
        );
      }).toList();

      return BarChartGroupData(
        x: index,
        barRods: [
          BarChartRodData(
            toY: usage.values.fold(0.0, (sum, hours) => sum + hours),
            rodStackItems: rodStackItems,
            width: 22,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      );
    }).toList();
  }

  void _showMilestonesDialog(BuildContext context, int streakDays) {
    final milestones = [
      {'days': 3, 'asset': 'assets/white-belt.png'},
      {'days': 7, 'asset': 'assets/yellow-belt.png'},
      {'days': 14, 'asset': 'assets/orange-belt.png'},
      // Middle row in requested order: green, purple, blue
      {'days': 30, 'asset': 'assets/green-belt.png'},
      {'days': 60, 'asset': 'assets/purple-belt.png'},
      {'days': 90, 'asset': 'assets/blue-belt.png'},
      {'days': 120, 'asset': 'assets/red-belt.png'},
      {'days': 150, 'asset': 'assets/brown-belt.png'},
      {'days': 200, 'asset': 'assets/black-belt.png'},
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) {
        return FractionallySizedBox(
          heightFactor: 0.75,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text('Milestone Belts',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w600)),
                    CloseButton(),
                  ],
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: GridView.builder(
                    itemCount: milestones.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      childAspectRatio: 1.0,
                    ),
                    itemBuilder: (context, index) {
                      final m = milestones[index];
                      final days = m['days'] as int;
                      final progress =
                          (streakDays / days).toDouble().clamp(0.0, 1.0);
                      final beltColor = _beltColor(m['asset'] as String);
                      final isComplete = streakDays >= days;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _beltImage(m['asset'] as String),
                          const SizedBox(height: 8),
                          Text(
                            '${m['days']} days',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 80,
                            child: Transform.translate(
                              offset: const Offset(11, 0),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 58,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value:
                                            progress.isFinite ? progress : 0.0,
                                        backgroundColor: Colors.grey.shade300,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                                beltColor),
                                        minHeight: 6,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: isComplete
                                        ? const Icon(
                                            Icons.check_circle,
                                            color: Colors.green,
                                            size: 16,
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _beltImage(String asset) {
    return SizedBox(
      width: 80,
      height: 60,
      child: Image.asset(asset, fit: BoxFit.contain),
    );
  }

  Color _beltColor(String asset) {
    if (asset.contains('white-belt')) return Colors.white;
    if (asset.contains('yellow-belt')) return Colors.amber;
    if (asset.contains('orange-belt')) return Colors.orange;
    if (asset.contains('green-belt')) return Colors.green;
    if (asset.contains('purple-belt')) return Colors.purple;
    if (asset.contains('blue-belt')) return Colors.blue;
    if (asset.contains('red-belt')) return Colors.red;
    if (asset.contains('brown-belt')) return Colors.brown;
    if (asset.contains('black-belt')) return Colors.black87;
    return Colors.orange;
  }
}
