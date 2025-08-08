// lib/widgets/charts/heatmap_chart.dart
import 'package:flutter/material.dart';
import 'package:fl_heatmap/fl_heatmap.dart';
import 'package:intl/intl.dart';
import '../../models/record.dart';
import '../../models/challenge.dart';

// As suggested by the official documentation, we can create a custom item
// to hold extra payload, like the full date for our tooltip.
class HibiHeatmapItem extends HeatmapItem {
  final DateTime date;

  HibiHeatmapItem({
    required this.date,
    required double value,
    required String unit,
    required String xAxisLabel, // Week of Year
    required String yAxisLabel, // Day of Week
  }) : super(
            value: value,
            unit: unit,
            xAxisLabel: xAxisLabel,
            yAxisLabel: yAxisLabel);
}

class HeatmapChart extends StatefulWidget {
  final List<Record> records;
  final Challenge challenge;

  const HeatmapChart({super.key, required this.records, required this.challenge});

  @override
  State<HeatmapChart> createState() => _HeatmapChartState();
}

class _HeatmapChartState extends State<HeatmapChart> {
  HeatmapData? heatmapData;
  HibiHeatmapItem? selectedItem;

  @override
  void initState() {
    super.initState();
    _initHeatmapData();
  }

  @override
  void didUpdateWidget(covariant HeatmapChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.records != oldWidget.records) {
      _initHeatmapData();
    }
  }

  // This is the core logic to transform our app's data into the format fl_heatmap requires
  void _initHeatmapData() {
    // 1. Process records into a map of daily success counts
    final Map<DateTime, int> dailySuccessCounts = {};
    for (var record in widget.records.where((r) => r.isSuccess)) {
      final day = DateTime(record.timestamp.year, record.timestamp.month, record.timestamp.day);
      dailySuccessCounts[day] = (dailySuccessCounts[day] ?? 0) + 1;
    }

    // 2. Define rows (days of the week) and columns (weeks of the year)
    final rows = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    // We will show the last 26 weeks (~6 months) for a good mobile view
    const weeksToShow = 26;
    final today = DateTime.now();
    final columns = List.generate(weeksToShow, (i) {
        final date = today.subtract(Duration(days: (weeksToShow - 1 - i) * 7));
        // Use ISO 8601 week number for accuracy
        final weekOfYear = (date.difference(DateTime(date.year, 1, 1)).inDays / 7).ceil();
        return 'W$weekOfYear';
    }).toList();

    // 3. Create a HeatmapItem for each of the last (weeksToShow * 7) days
    final Map<String, Map<String, HibiHeatmapItem>> itemsMap = {};
    for (int i = 0; i < weeksToShow * 7; i++) {
        final date = today.subtract(Duration(days: i));
        final dateOnly = DateTime(date.year, date.month, date.day);
        
        final count = dailySuccessCounts[dateOnly] ?? 0;

        final weekOfYear = (date.difference(DateTime(date.year, 1, 1)).inDays / 7).ceil();
        final colLabel = 'W$weekOfYear';
        final rowLabel = rows[date.weekday % 7]; // Sunday = 7 % 7 = 0
        
        // Ensure the column exists in our map before adding
        if (columns.contains(colLabel)) {
           itemsMap.putIfAbsent(colLabel, () => {})[rowLabel] = HibiHeatmapItem(
              date: dateOnly,
              value: count.toDouble(),
              unit: count == 1 ? 'time' : 'times',
              xAxisLabel: colLabel,
              yAxisLabel: rowLabel,
           );
        }
    }

    // 4. Flatten the map into a list, filling in any gaps with zero-value items
    final List<HeatmapItem> finalItems = [];
    for (var col in columns) {
      for (var row in rows) {
        final item = itemsMap[col]?[row];
        if (item != null) {
          finalItems.add(item);
        } else {
          // Add a dummy item to maintain the grid structure
          finalItems.add(HeatmapItem(value: 0, xAxisLabel: col, yAxisLabel: row));
        }
      }
    }
    
    if (finalItems.isEmpty) {
      setState(() => heatmapData = null);
      return;
    }

    setState(() {
      heatmapData = HeatmapData(
        rows: rows,
        columns: columns,
        items: finalItems,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    if (heatmapData == null) {
      return AspectRatio(
        aspectRatio: 2.5,
        child: Card(
          child: Center(
            child: Text(
              'No successful records to display.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ),
      );
    }

    final title = selectedItem != null && selectedItem!.value > 0
        ? '${selectedItem!.value.round()} ${selectedItem!.unit}'
        : 'Select a day';
    final subtitle = selectedItem != null && selectedItem!.value > 0
        ? DateFormat.yMMMd().format(selectedItem!.date)
        : 'Last ~6 months of activity';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(title, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            Text(subtitle, style: theme.textTheme.bodySmall),
            const SizedBox(height: 16),
            Heatmap(
              heatmapData: heatmapData!,
              
              onItemSelectedListener: (HeatmapItem? item) {
                // Ensure we only update state if it's our custom item type
                if (item is HibiHeatmapItem) {
                  setState(() {
                    selectedItem = item;
                  });
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}