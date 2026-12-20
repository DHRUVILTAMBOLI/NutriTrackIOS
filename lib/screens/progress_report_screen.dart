import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/user_model.dart';
import '../services/ai_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ProgressReportScreen extends StatefulWidget {
  final FirestoreService svc;
  const ProgressReportScreen({super.key, required this.svc});
  @override
  State<ProgressReportScreen> createState() => _ProgressReportScreenState();
}

class _ProgressReportScreenState extends State<ProgressReportScreen> {
  bool _loading = true;
  bool _generating = false;
  String _report = '';
  UserModel? _user;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final u = await widget.svc.getUser();
    if (!mounted) return;
    if (u == null || (u.subscriptionTier != 'Pro' && u.subscriptionTier != 'Premium')) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Weekly Progress Report is a Pro/Premium feature')));
      Navigator.pop(context);
      return;
    }
    setState(() { _user = u; _loading = false; });
  }

  Future<void> _generate() async {
    if (_user == null) return;
    setState(() => _generating = true);
    try {
      final since = DateTime.now().millisecondsSinceEpoch - const Duration(days: 7).inMilliseconds;
      final meals = await widget.svc.getMealsSince(since);
      if (meals.isEmpty) {
        setState(() => _report = 'No meals logged in the last 7 days. Start logging to get your report!');
        return;
      }
      final total = meals.fold<int>(0, (s, m) => s + m.calories);
      final summary = meals.map((m) => '- ${m.foodName} (${m.calories} kcal, ${m.protein}g protein)').join('\n');
      final text = await AiService.generateProgressReport(
        goal: _user!.fitnessGoal,
        mealsSummary: summary,
        totalCals: total,
        mealCount: meals.length,
        fastingFrequency: _user!.fastingFrequency,
        fastingType: _user!.fastingType,
      );
      if (!mounted) return;
      setState(() => _report = text);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Report failed: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Weekly Progress Report'), actions: [
        if (_report.isNotEmpty) IconButton(icon: const Icon(Icons.share_outlined), onPressed: () => Share.share(_report, subject: 'My NutriTrack Weekly Report'))
      ]),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('AI reviews your last 7 days of meals, fasting adherence and goal progress.', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _generating ? null : _generate,
            icon: _generating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.assessment_outlined),
            label: Text(_generating ? 'Analyzing...' : 'Generate Report'),
          ),
          const SizedBox(height: 16),
          if (_report.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('Tap generate to create your weekly report.', style: TextStyle(color: AppColors.textSecondary))))
          else
            Card(child: Padding(padding: const EdgeInsets.all(16), child: SelectableText(_report))),
        ],
      ),
    );
  }
}
