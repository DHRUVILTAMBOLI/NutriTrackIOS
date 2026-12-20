import 'package:flutter/material.dart';
import '../services/ai_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'confirm_meal_screen.dart';

class RecipeAnalyzerScreen extends StatefulWidget {
  final FirestoreService svc;
  const RecipeAnalyzerScreen({super.key, required this.svc});
  @override
  State<RecipeAnalyzerScreen> createState() => _RecipeAnalyzerScreenState();
}

class _RecipeAnalyzerScreenState extends State<RecipeAnalyzerScreen> {
  final _ctrl = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _result;

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _analyze() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    setState(() { _loading = true; _result = null; });
    try {
      final res = await AiService.analyzeRecipe(text);
      if (!mounted) return;
      setState(() => _result = res);
      if (res == null) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not analyze recipe')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _save() {
    if (_result == null) return;
    final today = DateTime.now();
    final date = '${today.year.toString().padLeft(4,'0')}-${today.month.toString().padLeft(2,'0')}-${today.day.toString().padLeft(2,'0')}';
    Navigator.push(context, MaterialPageRoute(builder: (_) => ConfirmMealScreen(svc: widget.svc, today: date, initial: _result!, imagePath: null)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recipe Analyzer')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Paste a recipe or ingredients list. AI will estimate total nutrition.', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 8,
            decoration: const InputDecoration(labelText: 'Recipe / ingredients', alignLabelWithHint: true),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _loading ? null : _analyze,
            icon: _loading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome),
            label: Text(_loading ? 'Analyzing...' : 'Analyze Recipe'),
          ),
          if (_result != null) ...[
            const SizedBox(height: 18),
            Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_result!['foodName']?.toString() ?? 'Recipe Result', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              _row('Calories', '${_result!['calories'] ?? 0} kcal'),
              _row('Protein', '${_result!['protein'] ?? 0} g'),
              _row('Carbs', '${_result!['carbs'] ?? 0} g'),
              _row('Fat', '${_result!['fat'] ?? 0} g'),
              _row('Fiber', '${_result!['fiber'] ?? 0} g'),
              const SizedBox(height: 12),
              ElevatedButton(onPressed: _save, child: const Text('Save as Meal')),
            ]))),
          ],
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(k, style: const TextStyle(color: AppColors.textSecondary)), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))]),
  );
}
