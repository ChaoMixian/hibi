// lib/widgets/record_list_item.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/record.dart';
import '../models/challenge.dart';

class RecordListItem extends StatelessWidget {
  final Record record;
  final List<ChallengeField> fields; // We need field definitions to show names

  const RecordListItem({
    super.key,
    required this.record,
    required this.fields,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSuccess = record.isSuccess;
    final iconColor = isSuccess ? Colors.green : Colors.red;
    final iconData = isSuccess ? Icons.check_circle_outline : Icons.highlight_off;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            Icon(iconData, color: iconColor, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('yyyy-MM-dd HH:mm').format(record.timestamp),
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  if (record.values.isNotEmpty)
                    Text(
                      _generateSubtitle(),
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  else
                     Text(
                      isSuccess ? "Success" : "Failure",
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                     )
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper to create a summary from custom field values
  String _generateSubtitle() {
    String subtitle = '';
    record.values.forEach((fieldId, recordValue) {
      final field = fields.firstWhere((f) => f.id == fieldId, orElse: () => ChallengeField(challengeId: 0, name:'Unknown', type:''));
      if(field.name.isNotEmpty) {
        subtitle += '${field.name}: ${recordValue.value}, ';
      }
    });
    return subtitle.isNotEmpty ? subtitle.substring(0, subtitle.length - 2) : 'No details';
  }
}