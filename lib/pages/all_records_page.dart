// lib/pages/all_records_page.dart
import 'package:flutter/material.dart';
// --- NEW: Import the slidable package ---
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

  // --- NEW: Method to handle the delete action ---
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
          // ... (Filter controls are the same) ...
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilterChip(label: const Text('All'), selected: _filterStatus == 'all', onSelected: (s) => s ? setState(() {_filterStatus = 'all'; _applyFilter();}) : null),
                const SizedBox(width: 8),
                FilterChip(label: const Text('Success'), selected: _filterStatus == 'success', onSelected: (s) => s ? setState(() {_filterStatus = 'success'; _applyFilter();}) : null),
                const SizedBox(width: 8),
                FilterChip(label: const Text('Failure'), selected: _filterStatus == 'failure', onSelected: (s) => s ? setState(() {_filterStatus = 'failure'; _applyFilter();}) : null),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _filteredRecords.isEmpty
                ? Center(
                    // ... (Empty state is the same) ...
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12.0),
                    itemCount: _filteredRecords.length,
                    itemBuilder: (context, index) {
                      final record = _filteredRecords[index];
                      // --- UPGRADED: Replace Dismissible with Slidable ---
                      return Slidable(
                        key: Key(record.id.toString()),
                        // Define the action pane that appears on swipe
                        endActionPane: ActionPane(
                          motion: const StretchMotion(), // An animation
                          children: [
                            SlidableAction(
                              onPressed: (context) {
                                // When the button is pressed, call our delete method
                                _deleteRecord(record);
                              },
                              backgroundColor: Colors.red,
                              foregroundColor: Colors.white,
                              icon: Icons.delete,
                              label: 'Delete',
                            ),
                          ],
                        ),
                        // The main content of the list item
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