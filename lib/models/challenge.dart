// lib/models/challenge.dart
import 'package:flutter/foundation.dart';

// --- Goal Enums ---
enum GoalType { streak, daily, weekly, monthly }
enum StreakRule { continueOnSuccess, breakOnFailure }

class Challenge {
  int? id;
  String name;
  String icon;
  String goalDescription; // Renamed from 'goal' for clarity
  int currentStreak;
  int longestStreak;
  DateTime createdAt;
  List<ChallengeField> fields;
  StreakRule streakRule;

  // --- NEW: Goal fields ---
  GoalType goalType;
  int goalValue; // e.g., 30 for days, 5 for times per week

  Challenge({
    this.id,
    required this.name,
    required this.icon,
    required this.goalDescription,
    this.currentStreak = 0,
    this.longestStreak = 0,
    required this.createdAt,
    this.fields = const [],
    this.streakRule = StreakRule.continueOnSuccess,
    this.goalType = GoalType.streak,
    this.goalValue = 30,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'goal_description': goalDescription,
      'current_streak': currentStreak,
      'longest_streak': longestStreak,
      'created_at': createdAt.toIso8601String(),
      'streak_rule': streakRule.toString(),
      'goal_type': goalType.toString(),
      'goal_value': goalValue,
    };
  }

  factory Challenge.fromMap(Map<String, dynamic> map) {
    return Challenge(
      id: map['id'],
      name: map['name'],
      icon: map['icon'],
      goalDescription: map['goal_description'],
      currentStreak: map['current_streak'],
      longestStreak: map['longest_streak'],
      createdAt: DateTime.parse(map['created_at']),
      streakRule: StreakRule.values.firstWhere((e) => e.toString() == map['streak_rule'], orElse: () => StreakRule.continueOnSuccess),
      goalType: GoalType.values.firstWhere((e) => e.toString() == map['goal_type'], orElse: () => GoalType.streak),
      goalValue: map['goal_value'],
    );
  }
}

class ChallengeField {
  int? id;
  int challengeId;
  String name;
  String type;
  String? options; // For slider ranges, custom text, units etc.
  int displayOrder; // For drag-and-drop reordering

  ChallengeField({
    this.id,
    required this.challengeId,
    required this.name,
    required this.type,
    this.options,
    this.displayOrder = 0,
  });

   Map<String, dynamic> toMap() {
    return {
      'id': id,
      'challenge_id': challengeId,
      'name': name,
      'type': type,
      'options': options,
      'display_order': displayOrder,
    };
  }

  factory ChallengeField.fromMap(Map<String, dynamic> map) {
    return ChallengeField(
      id: map['id'],
      challengeId: map['challenge_id'],
      name: map['name'],
      type: map['type'],
      options: map['options'],
      displayOrder: map['display_order'] ?? 0,
    );
  }
}