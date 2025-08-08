// lib/db/database_helper.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/challenge.dart';
import '../models/record.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    return _database ??= await _initDB('challenges_v3.db'); // Changed filename
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, fileName);
    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
      onConfigure: _onConfigure,
    );
  }

  Future _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE challenges (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        icon TEXT NOT NULL,
        goal_description TEXT NOT NULL,
        current_streak INTEGER NOT NULL DEFAULT 0,
        longest_streak INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        streak_rule TEXT NOT NULL,
        goal_type TEXT NOT NULL,
        goal_value INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE challenge_fields (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        challenge_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        options TEXT,
        display_order INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (challenge_id) REFERENCES challenges (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        challenge_id INTEGER NOT NULL,
        timestamp TEXT NOT NULL,
        is_success INTEGER NOT NULL,
        FOREIGN KEY (challenge_id) REFERENCES challenges (id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE record_values (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        record_id INTEGER NOT NULL,
        field_id INTEGER NOT NULL,
        value TEXT NOT NULL,
        FOREIGN KEY (record_id) REFERENCES records (id) ON DELETE CASCADE,
        FOREIGN KEY (field_id) REFERENCES challenge_fields (id) ON DELETE CASCADE
      )
    ''');
  }

  // --- Challenge Methods ---
  // Create Challenge (handles new display_order field)
  Future<Challenge> createChallenge(
    Challenge challenge,
    List<ChallengeField> fields,
  ) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      int challengeId = await txn.insert('challenges', challenge.toMap());
      challenge.id = challengeId;
      for (int i = 0; i < fields.length; i++) {
        final field = fields[i];
        field.challengeId = challengeId;
        field.displayOrder = i; // Assign order
        await txn.insert('challenge_fields', field.toMap());
      }
    });
    return challenge;
  }

  Future<List<Challenge>> getAllChallenges() async {
    final db = await instance.database;
    final maps = await db.query('challenges', orderBy: 'created_at DESC');
    if (maps.isEmpty) return [];

    // For each challenge, also fetch its custom fields
    List<Challenge> challenges = [];
    for (var map in maps) {
      Challenge challenge = Challenge.fromMap(map);
      challenge.fields = await getFieldsForChallenge(challenge.id!);
      challenges.add(challenge);
    }
    return challenges;
  }

  // --- Field Methods (NEW) ---
  // Get Fields (now ordered by display_order)
  Future<List<ChallengeField>> getFieldsForChallenge(int challengeId) async {
    final db = await instance.database;
    final maps = await db.query(
      'challenge_fields',
      where: 'challenge_id = ?',
      whereArgs: [challengeId],
      orderBy: 'display_order ASC',
    );
    return maps.map((map) => ChallengeField.fromMap(map)).toList();
  }

  // --- Record Methods (NEW) ---
  Future<void> createRecord(Record record, List<RecordValue> values) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      int recordId = await txn.insert('records', record.toMap());

      for (final value in values) {
        value.recordId = recordId;
        await txn.insert('record_values', value.toMap());
      }
    });
    // After creating a record, update the challenge's streak
    await _updateChallengeStreak(record.challengeId);
  }

  // --- Streak Logic (NEW) ---
  Future<void> _updateChallengeStreak(int challengeId) async {
    final db = await instance.database;

    // 1. Get the challenge's rule first
    final challengeData = await db.query(
      'challenges',
      where: 'id = ?',
      whereArgs: [challengeId],
    );
    if (challengeData.isEmpty) return;
    final rule = StreakRule.values.firstWhere(
      (e) => e.toString() == challengeData.first['streak_rule'],
      orElse: () => StreakRule.continueOnSuccess,
    );
    final longestStreak = challengeData.first['longest_streak'] as int;

    // 2. Get all records and group them by day
    final recordsMap = await db.query(
      'records',
      where: 'challenge_id = ?',
      whereArgs: [challengeId],
      orderBy: 'timestamp DESC',
    );
    final records = recordsMap.map((e) => Record.fromMap(e)).toList();

    Map<DateTime, List<Record>> recordsByDay = {};
    for (var record in records) {
      final day = DateTime(
        record.timestamp.year,
        record.timestamp.month,
        record.timestamp.day,
      );
      if (recordsByDay[day] == null) {
        recordsByDay[day] = [];
      }
      recordsByDay[day]!.add(record);
    }

    // 3. Calculate streak based on the rule
    int currentStreak = 0;
    DateTime today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    for (int i = 0; i < 365 * 10; i++) {
      // Check for up to 10 years
      DateTime dayToCheck = today.subtract(Duration(days: i));
      List<Record>? recordsForDay = recordsByDay[dayToCheck];

      bool isDaySuccessful;
      if (recordsForDay == null || recordsForDay.isEmpty) {
        // No records for this day.
        // If it's today, we don't break the streak yet. Otherwise, it's broken.
        isDaySuccessful = (i == 0);
        if (!isDaySuccessful) break; // Break streak if a past day is missed
      } else {
        if (rule == StreakRule.breakOnFailure) {
          // Any failure breaks the streak for the day
          isDaySuccessful = !recordsForDay.any((r) => !r.isSuccess);
        } else {
          // continueOnSuccess
          // Any success continues the streak for the day
          isDaySuccessful = recordsForDay.any((r) => r.isSuccess);
        }
      }

      if (isDaySuccessful) {
        currentStreak++;
      } else {
        break; // Streak broken
      }
    }

    // If there are no records for today, the streak is for past days, so subtract 1.
    if (recordsByDay[today] == null || recordsByDay[today]!.isEmpty) {
      currentStreak = currentStreak - 1;
    }
    currentStreak = currentStreak < 0 ? 0 : currentStreak;

    // 4. Update the database
    await db.update(
      'challenges',
      {
        'current_streak': currentStreak,
        'longest_streak': currentStreak > longestStreak
            ? currentStreak
            : longestStreak,
      },
      where: 'id = ?',
      whereArgs: [challengeId],
    );
  }

  // --- FIX 3: Modify the getRecordsForChallenge method signature and logic ---
  Future<List<Record>> getRecordsForChallenge(
    int challengeId, {
    bool all = false,
  }) async {
    final db = await instance.database;

    List<Map<String, Object?>> maps;
    if (all) {
      // If 'all' is true, fetch all records from the table
      maps = await db.query('records', orderBy: 'timestamp DESC');
    } else {
      // Otherwise, fetch records for a specific challenge
      maps = await db.query(
        'records',
        where: 'challenge_id = ?',
        whereArgs: [challengeId],
        orderBy: 'timestamp DESC',
      );
    }

    if (maps.isEmpty) {
      return [];
    }

    List<Record> records = [];
    for (var map in maps) {
      final record = Record.fromMap(map);
      final valueMaps = await db.query(
        'record_values',
        where: 'record_id = ?',
        whereArgs: [record.id],
      );

      record.values = {
        for (var v in valueMaps) v['field_id'] as int: RecordValue.fromMap(v),
      };
      records.add(record);
    }

    return records;
  }

  // --- NEW: Method to Update a Challenge ---
  // Update Challenge (handles new display_order field)
  Future<void> updateChallenge(
    Challenge challenge,
    List<ChallengeField> fields,
  ) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.update(
        'challenges',
        challenge.toMap(),
        where: 'id = ?',
        whereArgs: [challenge.id],
      );
      await txn.delete(
        'challenge_fields',
        where: 'challenge_id = ?',
        whereArgs: [challenge.id],
      );
      for (int i = 0; i < fields.length; i++) {
        final field = fields[i];
        field.challengeId = challenge.id!;
        field.displayOrder = i; // Assign new order
        await txn.insert('challenge_fields', field.toMap());
      }
    });
  }

  // --- NEW: Method to Delete a Challenge ---
  Future<void> deleteChallenge(int challengeId) async {
    final db = await instance.database;
    // Using a transaction ensures that if one delete fails, none are committed.
    // The ON DELETE CASCADE foreign key constraint should handle deleting
    // associated fields and records automatically.
    await db.delete('challenges', where: 'id = ?', whereArgs: [challengeId]);
  }

  // --- NEW: Method to Delete a Record ---
  Future<void> deleteRecord(int recordId, int challengeId) async {
    final db = await instance.database;
    await db.delete('records', where: 'id = ?', whereArgs: [recordId]);
    // After deleting a record, the streak must be recalculated.
    await _updateChallengeStreak(challengeId);
  }

  Future close() async {
    final db = _database;
    if (db != null) {
      db.close();
      _database = null;
    }
  }
}
