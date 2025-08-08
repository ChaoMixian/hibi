// lib/widgets/record_list_item.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import '../models/record.dart';
import '../models/challenge.dart';

class RecordListItem extends StatelessWidget {
  final Record record;
  final List<ChallengeField> fields;

  const RecordListItem({
    super.key,
    required this.record,
    required this.fields,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSuccess = record.isSuccess;
    final iconColor = isSuccess ? Colors.green.shade600 : Colors.red.shade600;
    final iconData = isSuccess ? Icons.check_circle_outline : Icons.highlight_off;

    // Decode options to get custom success/failure text
    final booleanFieldWithOptions = fields.firstWhere(
      (f) => f.type == 'boolean' && f.options != null && f.options!.isNotEmpty,
      orElse: () => ChallengeField(challengeId: 0, name: '', type: ''), // Return a dummy if not found
    );
    Map<String, dynamic> options = {};
    if (booleanFieldWithOptions.options != null && booleanFieldWithOptions.options!.isNotEmpty) {
      options = json.decode(booleanFieldWithOptions.options!);
    }
    final successText = options['success_text'] ?? 'Success';
    final failureText = options['failure_text'] ?? 'Failure';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6.0),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
        child: Row(
          children: [
            Icon(iconData, color: iconColor, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isSuccess ? successText : failureText,
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('yyyy-MM-dd HH:mm').format(record.timestamp),
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  if (_generateSubtitle().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      _generateSubtitle(),
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    )
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _generateSubtitle() {
    String subtitle = '';
    // We only want to show subtitles for fields that are not the main boolean success/failure
    final detailFields = fields.where((f) => f.type != 'boolean');

    for (var field in detailFields) {
       final recordValue = record.values[field.id];
       if(recordValue != null) {
         subtitle += '${field.name}: ${recordValue.value} · ';
       }
    }
    return subtitle.isNotEmpty ? subtitle.substring(0, subtitle.length - 3) : '';
  }
}