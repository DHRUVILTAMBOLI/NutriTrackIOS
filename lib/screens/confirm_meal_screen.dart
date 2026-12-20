import 'package:flutter/material.dart';
import '../models/meal_record.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ConfirmMealScreen extends StatefulWidget {
  final FirestoreService svc;
  final String today;
  final Map<String, dynamic> initial;
  final String? imagePath;
  const ConfirmMealScreen({super.key, required this.svc, required this.today, required this.initial, this.imagePath});
  @override
  State<ConfirmMealScreen> createState() => _ConfirmMealScreenState();
}

class _ConfirmMealScreenState extends State<ConfirmMealScreen> {
  final _name = TextEditingController();
  final _cal = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  final _grams = TextEditingController();
  final _fiber = TextEditingController();
  final _vitC = TextEditingController();
  final _iron = TextEditingController();
  final _calcium = TextEditingController();
  String _mealType = 'Snack';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final m = widget.initial;
    _name.text = (m['foodName'] ?? '').toString();
    _cal.text = _n(m['calories']);
    _protein.text = _n(m['protein']);
    _carbs.text = _n(m['carbs']);
    _fat.text = _n(m['fat']);
    _grams.text = _n(m['grams'], fallback: '100');
    _fiber.text = _n(m['fiber']);
    _vitC.text = _n(m['vitaminC']);
    _iron.text = _n(m['iron']);
    _calcium.text = _n(m['calcium']);
  }

  String _n(dynamic v, {String fallback = ''}) {
    if (v == null) return fallback;
    if (v is num) return v.round().toString();
    final s = v.toString();
    return s.isEmpty ? fallback : s;
  }

  int _p(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  @override
  void dispose() {
    for (final c in [_name,_cal,_protein,_carbs,_fat,_grams,_fiber,_vitC,_iron,_calcium]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Food name required'))); return; }
    final uid = widget.svc.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      final meal = MealRecord(
        mealId: '',
        uid: uid,
        date: widget.today,
        mealType: _mealType,
        foodName: name,
        calories: _p(_cal),
        protein: _p(_protein),
        carbs: _p(_carbs),
        fat: _p(_fat),
        grams: _p(_grams),
        fiber: _p(_fiber),
        vitaminC: _p(_vitC),
        iron: _p(_iron),
        calcium: _p(_calcium),
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      await widget.svc.addMeal(meal);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Meal saved')));
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final alts = (widget.initial['alternativeNames'] as List?)?.map((e) => e.toString()).where((e) => e.isNotEmpty).toList() ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Confirm Meal')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (alts.isNotEmpty) ...[
            const Text('Suggestions', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: alts.map((a) => ActionChip(label: Text(a), onPressed: () => setState(() => _name.text = a))).toList()),
            const SizedBox(height: 14),
          ],
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Food name', prefixIcon: Icon(Icons.restaurant))),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _mealType,
            decoration: const InputDecoration(labelText: 'Meal type'),
            items: const ['Breakfast','Lunch','Dinner','Snack'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _mealType = v ?? 'Snack'),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _cal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Calories (kcal)'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _grams, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Grams'))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _protein, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Protein (g)'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _carbs, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Carbs (g)'))),
          ]),
          const SizedBox(height: 12),
          TextField(controller: _fat, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fat (g)')),
          const SizedBox(height: 18),
          const Text('Micronutrients (optional)', style: TextStyle(color: AppColors.accentGreen, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: TextField(controller: _fiber, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Fiber (g)'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _vitC, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Vit C (mg)'))),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: _iron, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Iron (mg)'))),
            const SizedBox(width: 12),
            Expanded(child: TextField(controller: _calcium, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Calcium (mg)'))),
          ]),
          const SizedBox(height: 22),
          ElevatedButton.icon(
            onPressed: _saving ? null : _save,
            icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.check),
            label: Text(_saving ? 'Saving...' : 'Save Meal'),
          ),
        ],
      ),
    );
  }
}

