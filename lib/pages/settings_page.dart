// lib/pages/settings_page.dart
import 'dart:io';
import 'package:flutter/material.dart';
// --- FIX 1: Import 'path' with a prefix 'p' to avoid name conflicts ---
import 'package:path/path.dart' as p;
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../db/database_helper.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Backup Data'),
            subtitle: const Text('Save your data to a local file'),
            onTap: _backupDatabase,
          ),
          ListTile(
            leading: const Icon(Icons.restore_page_outlined),
            title: const Text('Restore Data'),
            subtitle: const Text('Restore data from a backup file'),
            onTap: _restoreDatabase,
          ),
        ],
      ),
    );
  }

  Future<void> _backupDatabase() async {
    try {
      await DatabaseHelper.instance.close();
      final dbFolder = await getDatabasesPath();
      // --- Use the prefixed 'p' to call join ---
      final dbFile = File(p.join(dbFolder, 'challenges_v3.db'));

      if (!await dbFile.exists()) {
        _showDialog('Backup Failed', 'Database file not found.');
        return;
      }

      if (!mounted) return;

      final RenderBox? box = context.findRenderObject() as RenderBox?;
      await Share.shareXFiles(
        [XFile(dbFile.path)],
        text: 'Challenge Tracker Data Backup',
        sharePositionOrigin: box!.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e) {
      _showDialog('Backup Failed', 'An error occurred: $e');
    } finally {
      await DatabaseHelper.instance.database;
    }
  }

  Future<void> _restoreDatabase() async {
     try {
      final result = await FilePicker.platform.pickFiles();
      if (result == null || result.files.single.path == null) {
        return;
      }
      
      await DatabaseHelper.instance.close();
      final pickedFile = File(result.files.single.path!);
      final dbFolder = await getDatabasesPath();
      // --- Use the prefixed 'p' to call join ---
      final targetPath = p.join(dbFolder, 'challenges_v3.db');
      
      await pickedFile.copy(targetPath);
      await DatabaseHelper.instance.database;

      _showDialog('Restore Successful', 'Data has been restored. It is recommended to restart the app.');
    } catch (e) {
      _showDialog('Restore Failed', 'An error occurred: $e');
      await DatabaseHelper.instance.database;
    }
  }
  
  void _showDialog(String title, String message) {
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }
}