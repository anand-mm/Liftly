import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../workouts/data/workout_repository.dart';

class StatisticsScreen extends ConsumerWidget {
  const StatisticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workoutsAsync = ref.watch(workoutsWithDetailsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: workoutsAsync.when(
        data: (workouts) {
          if (workouts.isEmpty) {
            return const Center(child: Text('Not enough data for analytics.'));
          }

          // Simple workout frequency chart (Workouts per day for the last 7 days)
          final now = DateTime.now();
          final List<BarChartGroupData> barGroups = [];
          
          for (int i = 6; i >= 0; i--) {
            final date = now.subtract(Duration(days: i));
            final workoutsOnDate = workouts.where((w) {
              return w.workout.date.year == date.year &&
                     w.workout.date.month == date.month &&
                     w.workout.date.day == date.day;
            }).length;
            
            barGroups.add(
              BarChartGroupData(
                x: 6 - i,
                barRods: [
                  BarChartRodData(
                    toY: workoutsOnDate.toDouble(),
                    color: Colors.blue,
                    width: 16,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              )
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              const Text('Workout Frequency (Last 7 Days)', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              SizedBox(
                height: 250,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    barGroups: barGroups,
                    titlesData: FlTitlesData(
                      show: true,
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final date = now.subtract(Duration(days: 6 - value.toInt()));
                            return Text(DateFormat('E').format(date), style: const TextStyle(fontSize: 12));
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true, reservedSize: 28),
                      ),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    borderData: FlBorderData(show: false),
                    gridData: const FlGridData(show: false),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              const Text('More charts coming soon (Muscle Distribution, Volume)...', style: TextStyle(fontStyle: FontStyle.italic)),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(child: Text('Error: $e')),
      ),
    );
  }
}
