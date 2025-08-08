// lib/widgets/challenge_card.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/challenge.dart';
import '../models/record.dart'; // We'll need this for progress calculation

class ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  final List<Record> records; // Pass records to calculate progress
  final VoidCallback onTap;
  final VoidCallback? onMoreOptions;
  final VoidCallback? onCheckIn;

  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.records,
    required this.onTap,
    this.onMoreOptions,
    this.onCheckIn,
  });

  // Helper to calculate goal progress
  double _getGoalProgress() {
    if (challenge.goalValue <= 0) return 0;

    switch (challenge.goalType) {
      case GoalType.streak:
        return (challenge.currentStreak / challenge.goalValue).clamp(0.0, 1.0);
      case GoalType.daily:
        final today = DateTime.now();
        final todayRecords = records.where((r) => r.isSuccess && r.timestamp.year == today.year && r.timestamp.month == today.month && r.timestamp.day == today.day).length;
        return (todayRecords / challenge.goalValue).clamp(0.0, 1.0);
      case GoalType.weekly:
        final startOfWeek = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
        final weekRecords = records.where((r) => r.isSuccess && r.timestamp.isAfter(startOfWeek)).length;
        return (weekRecords / challenge.goalValue).clamp(0.0, 1.0);
      case GoalType.monthly:
        final startOfMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
        final monthRecords = records.where((r) => r.isSuccess && r.timestamp.isAfter(startOfMonth)).length;
        return (monthRecords / challenge.goalValue).clamp(0.0, 1.0);
    }
  }

  String _getGoalProgressText() {
    int currentValue = 0;
    switch (challenge.goalType) {
       case GoalType.streak:
        currentValue = challenge.currentStreak;
        return '$currentValue / ${challenge.goalValue} Day Streak';
      case GoalType.daily:
        final today = DateTime.now();
        currentValue = records.where((r) => r.isSuccess && r.timestamp.year == today.year && r.timestamp.month == today.month && r.timestamp.day == today.day).length;
        return '$currentValue / ${challenge.goalValue} Today';
      case GoalType.weekly:
        final startOfWeek = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1));
        currentValue = records.where((r) => r.isSuccess && r.timestamp.isAfter(startOfWeek)).length;
        return '$currentValue / ${challenge.goalValue} This Week';
      case GoalType.monthly:
        final startOfMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
        currentValue = records.where((r) => r.isSuccess && r.timestamp.isAfter(startOfMonth)).length;
        return '$currentValue / ${challenge.goalValue} This Month';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = _getGoalProgress();

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(Icons.flag_outlined, color: theme.colorScheme.primary, size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Text(challenge.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold))),
                  if (onCheckIn != null)
                    IconButton.filledTonal(
                      icon: const Icon(Icons.add_task),
                      onPressed: onCheckIn,
                      tooltip: 'Check In',
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStreakInfo(context, '🔥', 'Current', challenge.currentStreak.toString()),
                  _buildStreakInfo(context, '🏆', 'Longest', challenge.longestStreak.toString()),
                  _buildStreakInfo(context, '🎯', 'Goal', _getGoalProgressText()),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 12,
                  backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.5),
                  valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStreakInfo(BuildContext context, String emoji, String label, String value) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 20)),
        const SizedBox(height: 4),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}