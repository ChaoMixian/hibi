// lib/widgets/charts/heatmap_chart.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:collection/collection.dart';
// Add the following import if you are using a heatmap package, e.g.:
// import 'package:flutter_heatmap_calendar/flutter_heatmap_calendar.dart';
import '../../models/record.dart';
import '../../models/challenge.dart';

class HeatmapChart extends StatelessWidget {
  final List<Record> records;
  final Challenge challenge;

  const HeatmapChart({super.key, required this.records, required this.challenge});

  Map<int, int> _generateHeatmapData() {
    final Map<DateTime, int> dailyScores = {};
    final successRecords = records.where((r) => r.isSuccess).toList();

    for (var record in successRecords) {
      final day = DateTime(record.timestamp.year, record.timestamp.month, record.timestamp.day);
      dailyScores[day] = (dailyScores[day] ?? 0) + 1;
    }
    
    final Map<int, int> heatmapData = {};
    final today = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final day = today.subtract(Duration(days: i));
      final dateOnly = DateTime(day.year, day.month, day.day);
      heatmapData[i] = dailyScores[dateOnly] ?? 0;
    }
    return heatmapData;
  }

  @override
  Widget build(BuildContext context) {
    final data = _generateHeatmapData();
    final maxValue = (data.values.isNotEmpty ? data.values.reduce((a, b) => a > b ? a : b) : 1);

    // 生成一个7行（周），52列（年）的网格
    const int rows = 7;
    const int columns = 52;

    // 构建二维数组，填充数据
    List<List<int>> grid = List.generate(
      rows,
      (row) => List.generate(
        columns,
        (col) {
          int dayIndex = columns * rows - (col * rows + row) - 1;
          return data[dayIndex] ?? 0;
        },
      ),
    );

    return AspectRatio(
      aspectRatio: columns / rows,
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: rows * columns,
          itemBuilder: (context, index) {
            int row = index % rows;
            int col = index ~/ rows;
            int value = grid[row][col];
            Color color;
            if (value == 0) {
              color = Colors.grey[200]!;
            } else {
              double t = value / maxValue;
              color = Color.lerp(Colors.green[100], Colors.green[900], t)!;
            }
            return Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          },
        ),
      ),
    );
  }
}