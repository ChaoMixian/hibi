// lib/pages/all_records_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import '../models/challenge.dart';
import '../models/record.dart';
import '../widgets/record_list_item.dart';
import '../db/database_helper.dart';

class AllRecordsPage extends StatefulWidget {
  final Challenge challenge;
  final List<Record> allRecords;

  const AllRecordsPage({
    super.key,
    required this.challenge,
    required this.allRecords,
  });

  @override
  _AllRecordsPageState createState() => _AllRecordsPageState();
}

class _AllRecordsPageState extends State<AllRecordsPage> {
  late List<Record> _filteredRecords;
  late List<Record> _originalRecords;
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _originalRecords = List.from(widget.allRecords);
    _filteredRecords = List.from(widget.allRecords);
  }

  void _applyFilter() {
    setState(() {
      List<Record> tempRecords = _originalRecords;

      if (_filterStatus == 'success') {
        tempRecords = tempRecords.where((r) => r.isSuccess).toList();
      } else if (_filterStatus == 'failure') {
        tempRecords = tempRecords.where((r) => !r.isSuccess).toList();
      }
      
      _filteredRecords = tempRecords;
    });
  }

  void _deleteRecord(Record record) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this record? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              await DatabaseHelper.instance.deleteRecord(record.id!, widget.challenge.id!);
              
              setState(() {
                _originalRecords.removeWhere((r) => r.id == record.id);
                _filteredRecords.removeWhere((r) => r.id == record.id);
              });
              
              if (!mounted) return;
              Navigator.of(context).pop(); // Close the dialog
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Record deleted.'), backgroundColor: Colors.green)
              );
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.challenge.name} - All Records'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SegmentedButton<String>(
              segments: const [
                 ButtonSegment(value: 'all', label: Text('All'), icon: Icon(Icons.list_alt)),
                 ButtonSegment(value: 'success', label: Text('Success'), icon: Icon(Icons.check)),
                 ButtonSegment(value: 'failure', label: Text('Failure'), icon: Icon(Icons.close)),
              ],
              selected: {_filterStatus},
              onSelectionChanged: (newSelection) {
                setState(() {
                  _filterStatus = newSelection.first;
                  _applyFilter();
                });
              },
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _filteredRecords.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off, size: 48, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text('No records match your filter.', style: theme.textTheme.titleMedium),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12.0),
                    itemCount: _filteredRecords.length,
                    itemBuilder: (context, index) {
                      final record = _filteredRecords[index];
                      return Slidable(
                        key: Key(record.id.toString()),
                        endActionPane: ActionPane(
                          motion: const StretchMotion(),
                          children: [
                            SlidableAction(
                              onPressed: (context) => _deleteRecord(record),
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              icon: Icons.delete,
                              label: 'Delete',
                            ),
                          ],
                        ),
                        child: RecordListItem(
                          record: record,
                          fields: widget.challenge.fields,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}