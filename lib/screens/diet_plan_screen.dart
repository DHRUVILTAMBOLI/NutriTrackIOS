import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/user_model.dart';
import '../services/ai_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class DietPlanScreen extends StatefulWidget {
  final FirestoreService svc;
  const DietPlanScreen({super.key, required this.svc});
  @override
  State<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends State<DietPlanScreen> {
  String _diet = 'Both';
  String _budget = 'Mid';
  bool _loading = true;
  bool _generating = false;
  String _plan = '';
  UserModel? _user;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final u = await widget.svc.getUser();
    final paid = u != null && (u.subscriptionTier == 'Pro' || u.subscriptionTier == 'Premium');
    String plan = '';
    if (paid) {
      final doc = await FirebaseFirestore.instance.collection('diet_plans').doc(widget.svc.uid).get();
      plan = doc.data()?['planText']?.toString() ?? '';
    }
    if (!mounted) return;
    setState(() { _user = u; _plan = plan; _loading = false; });
    if (!paid && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('AI Dietitian is a Pro/Premium feature')));
      Navigator.pop(context);
    }
  }

  Future<void> _generate() async {
    if (_user == null) return;
    setState(() => _generating = true);
    try {
      final text = await AiService.generateDietPlan(
        goal: _user!.fitnessGoal,
        calories: _user!.dailyCalorieTarget,
        protein: _user!.dailyProteinTarget,
        dietPreference: _diet,
        budgetTier: _budget,
        fastingType: _user!.fastingType,
        fastingFrequency: _user!.fastingFrequency,
      );
      await FirebaseFirestore.instance.collection('diet_plans').doc(widget.svc.uid).set({
        'planText': text,
        'dietPreference': _diet,
        'budgetTier': _budget,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance.collection('diet_plans').doc(widget.svc.uid).collection('history').add({
        'planText': text,
        'dateFormatted': DateTime.now().toString(),
        'dietPreference': _diet,
        'budgetTier': _budget,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
      });
      if (!mounted) return;
      setState(() => _plan = text);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Generation failed: $e')));
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('AI Dietitian'), actions: [
        if (_plan.isNotEmpty) IconButton(icon: const Icon(Icons.share_outlined), onPressed: () => Share.share(_plan, subject: 'My NutriTrack Diet Plan'))
      ]),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${_user?.name ?? 'Your'} plan', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Goal: ${_user?.fitnessGoal ?? '-'}  |  ${_user?.dailyCalorieTarget ?? 0} kcal  |  ${_user?.dailyProteinTarget ?? 0}g protein', style: const TextStyle(color: AppColors.textSecondary)),
          ]))),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _diet,
            decoration: const InputDecoration(labelText: 'Diet preference'),
            items: const ['Vegetarian','Non-Vegetarian','Both'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _diet = v ?? 'Both'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _budget,
            decoration: const InputDecoration(labelText: 'Budget tier'),
            items: const ['Low','Mid','Mid-Rich','Rich','Super-Rich'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _budget = v ?? 'Mid'),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _generating ? null : _generate,
            icon: _generating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.auto_awesome),
            label: Text(_generating ? 'Generating 7-day plan...' : 'Generate Plan'),
          ),
          const SizedBox(height: 16),
          if (_plan.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('No active plan. Generate your precision 7-day plan.', style: TextStyle(color: AppColors.textSecondary))))
          else
            Card(child: Padding(padding: const EdgeInsets.all(16), child: SelectableText(_plan))),
        ],
      ),
    );
  }
}

