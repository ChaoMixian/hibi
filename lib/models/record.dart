// lib/models/record.dart

// Represents a single check-in/record for a challenge.
class Record {
  int? id;
  int challengeId;
  DateTime timestamp;
  bool isSuccess;
  // This will hold the custom field values, mapped by field ID.
  Map<int, RecordValue> values;

  Record({
    this.id,
    required this.challengeId,
    required this.timestamp,
    required this.isSuccess,
    this.values = const {},
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'challenge_id': challengeId,
      'timestamp': timestamp.toIso8601String(),
      'is_success': isSuccess ? 1 : 0,
    };
  }

  factory Record.fromMap(Map<String, dynamic> map) {
    return Record(
      id: map['id'],
      challengeId: map['challenge_id'],
      timestamp: DateTime.parse(map['timestamp']),
      isSuccess: map['is_success'] == 1,
    );
  }
}

// Represents the value for a single custom field in a record.
class RecordValue {
  int? id;
  int recordId;
  int fieldId;
  String value;

  RecordValue({
    this.id,
    required this.recordId,
    required this.fieldId,
    required this.value,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'record_id': recordId,
      'field_id': fieldId,
      'value': value,
    };
  }

  factory RecordValue.fromMap(Map<String, dynamic> map) {
    return RecordValue(
      id: map['id'],
      recordId: map['record_id'],
      fieldId: map['field_id'],
      value: map['value'],
    );
  }
}