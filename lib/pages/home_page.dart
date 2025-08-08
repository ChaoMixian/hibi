// lib/pages/home_page.dart
import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/challenge.dart';
import '../models/record.dart';
import '../widgets/challenge_card.dart';
import 'add_edit_challenge_page.dart';
import 'challenge_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Store all data in one future to avoid multiple DB calls
  late Future<Map<String, dynamic>> _dataFuture;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _dataFuture = _fetchAllData();
    });
  }

  Future<Map<String, dynamic>> _fetchAllData() async {
    final challenges = await DatabaseHelper.instance.getAllChallenges();
    final records = await DatabaseHelper.instance.getRecordsForChallenge(0, all: true); // Get all records
    return {'challenges': challenges, 'records': records};
  }

  void _onCheckIn(Challenge challenge) {
    // This is a placeholder for the actual check-in logic
    // We will navigate to the detail page to perform check-in
     Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => ChallengeDetailPage(challenge: challenge)),
    ).then((result) {
      if (result == true) _loadData();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Challenges Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () async {
              final result = await Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const AddEditChallengePage()),
              );
              if (result == true) _loadData();
            },
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _dataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final challenges = snapshot.data?['challenges'] as List<Challenge>? ?? [];
          final allRecords = snapshot.data?['records'] as List<Record>? ?? [];

          if (challenges.isEmpty) {
            return const Center(child: Text("No challenges yet. Let's add one!"));
          }
          
          return RefreshIndicator(
            onRefresh: () async => _loadData(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: challenges.length,
              itemBuilder: (context, index) {
                final challenge = challenges[index];
                final challengeRecords = allRecords.where((r) => r.challengeId == challenge.id).toList();
                return ChallengeCard(
                  challenge: challenge,
                  records: challengeRecords,
                  onTap: () async {
                    final result = await Navigator.of(context).push(MaterialPageRoute(builder: (context) => ChallengeDetailPage(challenge: challenge)));
                    if (result == true) _loadData();
                  },
                  onCheckIn: () => _onCheckIn(challenge),
                );
              },
            ),
          );
        },
      ),
    );
  }
}