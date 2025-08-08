// lib/pages/add_edit_challenge_page.dart
import 'package:flutter/material.dart';
import 'dart:convert';
import '../db/database_helper.dart';
import '../models/challenge.dart';

class AddEditChallengePage extends StatefulWidget {
  final Challenge? challenge;
  const AddEditChallengePage({super.key, this.challenge});

  @override
  _AddEditChallengePageState createState() => _AddEditChallengePageState();
}

class _AddEditChallengePageState extends State<AddEditChallengePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _goalDescController;
  late TextEditingController _goalValueController;
  late StreakRule _selectedRule;
  late GoalType _selectedGoalType;
  
  List<ChallengeField> _customFields = [];
  bool _isSaving = false;
  bool get _isEditMode => widget.challenge != null;

  @override
  void initState() {
    super.initState();
    if (_isEditMode) {
      final c = widget.challenge!;
      _nameController = TextEditingController(text: c.name);
      _goalDescController = TextEditingController(text: c.goalDescription);
      _goalValueController = TextEditingController(text: c.goalValue.toString());
      _selectedRule = c.streakRule;
      _selectedGoalType = c.goalType;
      _customFields = c.fields.map((f) => ChallengeField.fromMap(f.toMap())).toList();
    } else {
      _nameController = TextEditingController();
      _goalDescController = TextEditingController();
      _goalValueController = TextEditingController(text: '30');
      _selectedRule = StreakRule.continueOnSuccess;
      _selectedGoalType = GoalType.streak;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _goalDescController.dispose();
    _goalValueController.dispose();
    super.dispose();
  }

  void _addField() {
    setState(() {
      _customFields.add(ChallengeField(challengeId: 0, name: '', type: 'text'));
    });
  }

  void _removeField(int index) {
    setState(() {
      _customFields.removeAt(index);
    });
  }

  Future<void> _saveChallenge() async {
    for (var field in _customFields) {
      if (field.name.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please provide a name for all custom fields.'), backgroundColor: Colors.red));
        return;
      }
    }
    if (_formKey.currentState!.validate()) {
      setState(() { _isSaving = true; });
      final challengeToSave = Challenge(
        id: widget.challenge?.id,
        name: _nameController.text,
        goalDescription: _goalDescController.text,
        icon: widget.challenge?.icon ?? 'default_icon',
        createdAt: widget.challenge?.createdAt ?? DateTime.now(),
        streakRule: _selectedRule,
        goalType: _selectedGoalType,
        goalValue: int.tryParse(_goalValueController.text) ?? 30,
        currentStreak: widget.challenge?.currentStreak ?? 0,
        longestStreak: widget.challenge?.longestStreak ?? 0,
      );
      try {
        if (_isEditMode) {
          await DatabaseHelper.instance.updateChallenge(challengeToSave, _customFields);
        } else {
          await DatabaseHelper.instance.createChallenge(challengeToSave, _customFields);
        }
        if (mounted) Navigator.of(context).pop(true);
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error saving: $e')));
      } finally {
        if (mounted) setState(() { _isSaving = false; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Edit Challenge' : 'New Challenge'),
        actions: [
          IconButton(
            icon: _isSaving ? const SizedBox(width:20, height:20, child: CircularProgressIndicator(color: Colors.white)) : const Icon(Icons.check),
            onPressed: _isSaving ? null : _saveChallenge,
          )
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            _buildSectionTitle('Basic Information'),
            TextFormField(controller: _nameController, decoration: const InputDecoration(labelText: 'Challenge Name'), validator: (v) => v!.isEmpty ? 'Name is required' : null),
            const SizedBox(height: 16),
            TextFormField(controller: _goalDescController, decoration: const InputDecoration(labelText: 'Goal Description'), validator: (v) => v!.isEmpty ? 'Goal is required' : null),
            const SizedBox(height: 24),
            _buildSectionTitle('Rules & Goals'),
            DropdownButtonFormField<StreakRule>(
              value: _selectedRule,
              decoration: const InputDecoration(labelText: 'Streak Rule'),
              items: StreakRule.values.map((rule) => DropdownMenuItem(value: rule, child: Text(rule == StreakRule.continueOnSuccess ? 'Continue on Daily Success' : 'Break on Any Failure'))).toList(),
              onChanged: (v) => setState(() => _selectedRule = v!),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<GoalType>(
                  value: _selectedGoalType,
                  decoration: const InputDecoration(labelText: 'Goal Type'),
                  items: GoalType.values.map((type) => DropdownMenuItem(value: type, child: Text(type.toString().split('.').last))).toList(),
                  onChanged: (v) => setState(() => _selectedGoalType = v!),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: TextFormField(
                  controller: _goalValueController,
                  decoration: InputDecoration(labelText: _selectedGoalType == GoalType.streak ? 'Days' : 'Times'),
                  keyboardType: TextInputType.number,
                  validator: (v) => (int.tryParse(v!) ?? 0) <= 0 ? 'Invalid' : null,
                ),
              ),
            ]),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _buildSectionTitle('Custom Fields'),
              ElevatedButton.icon(icon: const Icon(Icons.add), label: const Text('Add'), onPressed: _addField),
            ]),
            _customFields.isEmpty
              ? const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('No custom fields. Add one!')))
              : ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _customFields.length,
                  itemBuilder: (context, index) => _buildFieldEditor(index),
                  onReorder: (oldIndex, newIndex) {
                    setState(() {
                      if (oldIndex < newIndex) newIndex -= 1;
                      final item = _customFields.removeAt(oldIndex);
                      _customFields.insert(newIndex, item);
                    });
                  },
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) => Padding(padding: const EdgeInsets.symmetric(vertical: 8.0), child: Text(title, style: Theme.of(context).textTheme.titleLarge));
  
  Widget _buildFieldEditor(int index) {
    final field = _customFields[index];
    final fieldTypes = ['text', 'boolean', 'rating', 'slider', 'number'];
    Map<String, dynamic> options = field.options != null && field.options!.isNotEmpty ? json.decode(field.options!) : {};
    
    // Create controllers for options to avoid UI glitches
    final successTextController = TextEditingController(text: options['success_text'] ?? 'Success');
    final failureTextController = TextEditingController(text: options['failure_text'] ?? 'Failure');

    return Card(
      key: ValueKey(field.hashCode),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
        child: Column(
          children: [
            Row(children: [
              const Icon(Icons.drag_handle),
              const SizedBox(width: 8),
              Expanded(child: TextFormField(initialValue: field.name, decoration: const InputDecoration(hintText: 'Field Name'), onChanged: (v) => field.name = v)),
              IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _removeField(index)),
            ]),
            DropdownButtonFormField<String>(
              value: field.type,
              decoration: const InputDecoration(labelText: 'Field Type'),
              items: fieldTypes.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
              onChanged: (v) => setState(() => field.type = v!),
            ),
            if (field.type == 'boolean')
              Row(children: [
                Expanded(child: TextFormField(controller: successTextController, decoration: const InputDecoration(labelText: 'Success Text'), onChanged: (v) { options['success_text'] = v; field.options = json.encode(options); })),
                const SizedBox(width: 16),
                Expanded(child: TextFormField(controller: failureTextController, decoration: const InputDecoration(labelText: 'Failure Text'), onChanged: (v) { options['failure_text'] = v; field.options = json.encode(options); })),
              ]),
            if (field.type == 'slider')
              Row(children: [
                Expanded(child: TextFormField(initialValue: options['min']?.toString() ?? '0', decoration: const InputDecoration(labelText: 'Min'), keyboardType: TextInputType.number, onChanged: (v) { options['min'] = int.tryParse(v) ?? 0; field.options = json.encode(options); })),
                const SizedBox(width: 16),
                Expanded(child: TextFormField(initialValue: options['max']?.toString() ?? '100', decoration: const InputDecoration(labelText: 'Max'), keyboardType: TextInputType.number, onChanged: (v) { options['max'] = int.tryParse(v) ?? 100; field.options = json.encode(options); })),
              ]),
            if (field.type == 'number')
              TextFormField(initialValue: options['unit'] ?? '', decoration: const InputDecoration(labelText: 'Unit (e.g., km, reps)'), onChanged: (v) { options['unit'] = v; field.options = json.encode(options); }),
          ],
        ),
      ),
    );
  }
}