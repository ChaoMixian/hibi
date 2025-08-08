// lib/pages/challenge_detail_page.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import '../models/challenge.dart';
import '../models/record.dart';
import '../db/database_helper.dart';
import '../widgets/record_list_item.dart';
import '../widgets/charts/heatmap_chart.dart';
import '../widgets/charts/weekly_bar_chart.dart';
import 'all_records_page.dart';
import 'add_edit_challenge_page.dart'; // Ensure this is imported

class ChallengeDetailPage extends StatefulWidget {
  final Challenge challenge;
  const ChallengeDetailPage({super.key, required this.challenge});

  @override
  _ChallengeDetailPageState createState() => _ChallengeDetailPageState();
}

class _ChallengeDetailPageState extends State<ChallengeDetailPage> {
  late Challenge _challenge;
  late Future<List<Record>> _recordsFuture;
  bool _didDataChange = false;

  @override
  void initState() {
    super.initState();
    _challenge = widget.challenge;
    _loadRecords();
  }

  void _loadRecords() {
    setState(() {
      _recordsFuture = DatabaseHelper.instance.getRecordsForChallenge(
        _challenge.id!,
      );
    });
  }

  Future<bool> _onWillPop() {
    Navigator.of(context).pop(_didDataChange);
    return Future.value(false);
  }

  Future<void> _reloadData() async {
    final db = DatabaseHelper.instance;
    final challenges = await db.getAllChallenges();
    setState(() {
      _challenge = challenges.firstWhere(
        (c) => c.id == _challenge.id,
        orElse: () => _challenge,
      );
      _didDataChange = true;
    });
    _loadRecords();
  }

  void _performCheckIn() {
    final Map<int, dynamic> formValues = {};
    bool isSuccess = true;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Record for "${_challenge.name}"',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      title: const Text('Was today a success?'),
                      value: isSuccess,
                      onChanged: (bool value) =>
                          setModalState(() => isSuccess = value),
                    ),
                    const Divider(),
                    ..._challenge.fields.map((field) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                        child: _buildFormField(
                          field,
                          formValues,
                          setModalState,
                        ),
                      );
                    }).toList(),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => _saveRecord(isSuccess, formValues),
                        child: const Text('Save Record'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _saveRecord(bool isSuccess, Map<int, dynamic> formValues) async {
    final newRecord = Record(
      challengeId: _challenge.id!,
      timestamp: DateTime.now(),
      isSuccess: isSuccess,
    );
    final List<RecordValue> values = [];
    formValues.forEach((fieldId, value) {
      values.add(
        RecordValue(recordId: 0, fieldId: fieldId, value: value.toString()),
      );
    });
    try {
      await DatabaseHelper.instance.createRecord(newRecord, values);
      Navigator.pop(context); // Close bottom sheet
      await _reloadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Record saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving record: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFormField(
    ChallengeField field,
    Map<int, dynamic> formValues,
    StateSetter setModalState,
  ) {
    Map<String, dynamic> options =
        field.options != null && field.options!.isNotEmpty
        ? json.decode(field.options!)
        : {};
    switch (field.type) {
      case 'text':
        return TextFormField(
          decoration: InputDecoration(labelText: field.name),
          onChanged: (value) => formValues[field.id!] = value,
        );
      case 'boolean':
        return SwitchListTile(
          title: Text(field.name),
          value: formValues[field.id!] ?? false,
          onChanged: (value) =>
              setModalState(() => formValues[field.id!] = value),
        );
      case 'rating':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(field.name, style: Theme.of(context).textTheme.bodyLarge),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: List.generate(
                5,
                (index) => IconButton(
                  icon: Icon(
                    (formValues[field.id!] ?? 0) > index
                        ? Icons.star
                        : Icons.star_border,
                    color: Colors.amber,
                  ),
                  onPressed: () =>
                      setModalState(() => formValues[field.id!] = index + 1),
                ),
              ),
            ),
          ],
        );
      case 'slider':
        double min = (options['min'] ?? 0.0).toDouble();
        double max = (options['max'] ?? 100.0).toDouble();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${field.name}: ${(formValues[field.id!] ?? min).round()}'),
            Slider(
              value: (formValues[field.id!] ?? min).toDouble().clamp(min, max),
              min: min,
              max: max,
              divisions: (max - min).round(),
              label: (formValues[field.id!] ?? min).round().toString(),
              onChanged: (value) =>
                  setModalState(() => formValues[field.id!] = value),
            ),
          ],
        );
      case 'number':
        return TextFormField(
          decoration: InputDecoration(
            labelText: field.name,
            suffixText: options['unit'] ?? '',
          ),
          keyboardType: TextInputType.number,
          onChanged: (value) =>
              formValues[field.id!] = num.tryParse(value) ?? 0,
        );
      default:
        return Text('Unsupported field type: ${field.type}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () {
        Navigator.pop(context, _didDataChange);
        return Future.value(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_challenge.name),
          actions: [
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) =>
                        AddEditChallengePage(challenge: _challenge),
                  ),
                );
                if (result == true) _reloadData();
              },
            ),
          ],
        ),
        body: FutureBuilder<List<Record>>(
          future: _recordsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const Center(child: CircularProgressIndicator());
            if (!snapshot.hasData || snapshot.hasError)
              return const Center(child: Text("Could not load records."));

            final records = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16.0),
              children: [
                _buildStatsGrid(records),
                const SizedBox(height: 24),
                _buildSectionTitle('Activity Heatmap (Last Year)'),
                HeatmapChart(records: records, challenge: _challenge),
                const SizedBox(height: 24),
                _buildSectionTitle('Weekly Performance'),
                WeeklyBarChart(records: records),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildSectionTitle('Recent Records'),
                    TextButton(
                      onPressed: () {
                        if (records.isNotEmpty) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AllRecordsPage(
                                challenge: _challenge,
                                allRecords: records,
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text('View All'),
                    ),
                  ],
                ),
                // --- THIS IS THE FIX ---
                // We remove the Column and add the items directly to the ListView's children.
                if (records.isEmpty)
                  const Text('No records yet.')
                else
                  ...records
                      .take(3)
                      .map(
                        (r) => RecordListItem(
                          record: r,
                          fields: _challenge.fields,
                        ),
                      ),
              ],
            );
          },
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _performCheckIn,
          label: const Text('Check In'),
          icon: const Icon(Icons.add_task),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Text(
    title,
    style: Theme.of(
      context,
    ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
  );
  Widget _buildStatsGrid(List<Record> records) {
    final successRate = records.isEmpty
        ? 0.0
        : records.where((r) => r.isSuccess).length / records.length;
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 2.5,
      children: [
        _buildStatItem(
          'Current Streak',
          _challenge.currentStreak.toString(),
          Icons.whatshot_outlined,
        ),
        _buildStatItem(
          'Longest Streak',
          _challenge.longestStreak.toString(),
          Icons.military_tech_outlined,
        ),
        _buildStatItem(
          'Total Records',
          records.length.toString(),
          Icons.format_list_numbered,
        ),
        _buildStatItem(
          'Success Rate',
          '${(successRate * 100).toStringAsFixed(1)}%',
          Icons.pie_chart_outline,
        ),
      ],
    );
  }

  // --- NEW: Widget to build the list from the Future ---
  Widget _buildRecordsList() {
    return FutureBuilder<List<Record>>(
      future: _recordsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final records = snapshot.data;
        if (records == null || records.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(24.0),
              child: Center(
                child: Text('No records yet. Check in to get started!'),
              ),
            ),
          );
        }

        // Display only the 5 most recent records
        final recentRecords = records.take(5).toList();
        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: recentRecords.length,
          itemBuilder: (context, index) {
            return RecordListItem(
              record: recentRecords[index],
              fields: _challenge.fields, // Pass the field definitions
            );
          },
        );
      },
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceVariant.withOpacity(0.5),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(label, style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
