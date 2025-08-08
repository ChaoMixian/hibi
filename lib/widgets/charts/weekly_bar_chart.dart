// lib/widgets/charts/weekly_bar_chart.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../models/record.dart';

class WeeklyBarChart extends StatelessWidget {
  final List<Record> records;
  const WeeklyBarChart({super.key, required this.records});

  @override
  Widget build(BuildContext context) {
    final data = _generateWeeklyData();
    final theme = Theme.of(context);
    final maxValue = data.isEmpty ? 5.0 : (data.map((d) => d.y).reduce((a, b) => a > b ? a : b) * 1.2).clamp(5, double.infinity);

    return AspectRatio(
      aspectRatio: 1.7,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxValue.toDouble(),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              // --- THIS IS THE FIX ---
              // The `tooltipBgColor` property is replaced by the `getTooltipColor` callback.
              getTooltipColor: (group) => Colors.blueGrey.withOpacity(0.8),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.round()} times',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  const style = TextStyle(fontWeight: FontWeight.bold, fontSize: 14);
                  final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
                  return SideTitleWidget(axisSide: meta.axisSide, child: Text(days[value.toInt()], style: style));
                },
                reservedSize: 38,
              ),
            ),
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          barGroups: data.map((d) => BarChartGroupData(
            x: d.x, 
            barRods: [
              BarChartRodData(
                toY: d.y, 
                color: theme.colorScheme.primary, 
                width: 16,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(4),
                )
              )
            ]
          )).toList(),
        ),
      ),
    );
  }

  List<_BarData> _generateWeeklyData() {
    final List<_BarData> barData = List.generate(7, (index) => _BarData(index, 0));
    final today = DateTime.now();
    final startOfWeek = today.subtract(Duration(days: today.weekday - 1));
    
    // Filter records for the current week only
    final successRecordsThisWeek = records.where((r) {
      final recordDate = DateTime(r.timestamp.year, r.timestamp.month, r.timestamp.day);
      return r.isSuccess && !recordDate.isBefore(startOfWeek);
    });

    for (var record in successRecordsThisWeek) {
      final weekday = record.timestamp.weekday - 1; // Monday is 0
      barData[weekday].y += 1;
    }
    return barData;
  }
}

class _BarData {
  final int x;
  double y;
  _BarData(this.x, this.y);
}