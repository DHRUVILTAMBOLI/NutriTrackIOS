import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  final FirestoreService svc;
  final bool embedded;
  const ProfileScreen({super.key, required this.svc, this.embedded = false});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _calTarget = TextEditingController();
  final _proteinTarget = TextEditingController();
  String _gender = 'Male';
  String _activity = 'Moderate';
  String _goal = 'Maintenance';
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose(); _age.dispose(); _height.dispose(); _weight.dispose(); _calTarget.dispose(); _proteinTarget.dispose();
    super.dispose();
  }

  void _load(UserModel u) {
    if (_loaded) return;
    _name.text = u.name;
    _age.text = u.age == 0 ? '' : u.age.toString();
    _height.text = u.heightCm == 0 ? '' : u.heightCm.toStringAsFixed(0);
    _weight.text = u.weightKg == 0 ? '' : u.weightKg.toStringAsFixed(1);
    _calTarget.text = u.dailyCalorieTarget.toString();
    _proteinTarget.text = u.dailyProteinTarget.toString();
    _gender = u.gender.isNotEmpty ? u.gender : 'Male';
    _activity = u.activityLevel.isNotEmpty ? u.activityLevel : 'Moderate';
    _goal = u.fitnessGoal.isNotEmpty ? u.fitnessGoal : 'Maintenance';
    _loaded = true;
  }

  Future<void> _save(UserModel base) async {
    setState(() => _saving = true);
    try {
      final updated = UserModel(
        uid: base.uid,
        name: _name.text.trim(),
        username: base.username,
        email: base.email,
        age: int.tryParse(_age.text.trim()) ?? 0,
        gender: _gender,
        heightCm: double.tryParse(_height.text.trim()) ?? 0,
        weightKg: double.tryParse(_weight.text.trim()) ?? 0,
        activityLevel: _activity,
        fitnessGoal: _goal,
        targetWeightChangeKg: base.targetWeightChangeKg,
        targetTimeframeDuration: base.targetTimeframeDuration,
        targetTimeframeUnit: base.targetTimeframeUnit,
        dailyCalorieTarget: int.tryParse(_calTarget.text.trim()) ?? 2000,
        dailyProteinTarget: int.tryParse(_proteinTarget.text.trim()) ?? 120,
        subscriptionTier: base.subscriptionTier,
        totalProteinEarned: base.totalProteinEarned,
        walletBalance: base.walletBalance,
        rank: base.rank,
        currentStreak: base.currentStreak,
        fastingFrequency: base.fastingFrequency,
        fastingType: base.fastingType,
      );
      await widget.svc.saveUser(updated);
      final fb = FirebaseAuth.instance.currentUser;
      if (fb != null && _name.text.trim().isNotEmpty) {
        await fb.updateDisplayName(_name.text.trim());
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = StreamBuilder<UserModel?>(
      stream: widget.svc.userStream(),
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) return const Center(child: CircularProgressIndicator());
        _load(user);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (!widget.embedded) const SizedBox.shrink(),
            const Text('Profile', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(user.email, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            _section('Personal'),
            TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _age, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Age'))),
              const SizedBox(width: 12),
              Expanded(child: _drop('Gender', _gender, ['Male', 'Female', 'Other'], (v) => setState(() => _gender = v))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _height, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Height (cm)'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _weight, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weight (kg)'))),
            ]),
            const SizedBox(height: 18),
            _section('Goals & Activity'),
            _drop('Activity level', _activity, ['Sedentary', 'Light', 'Moderate', 'Active', 'Very Active'], (v) => setState(() => _activity = v)),
            const SizedBox(height: 12),
            _drop('Fitness goal', _goal, ['Weight Loss', 'Maintenance', 'Muscle Gain'], (v) => setState(() => _goal = v)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _calTarget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily calories (kcal)'))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _proteinTarget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Daily protein (g)'))),
            ]),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _saving ? null : () => _save(user),
              child: _saving ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Save Profile'),
            ),
            const SizedBox(height: 20),
          ],
        );
      },
    );
    if (widget.embedded) return SafeArea(child: content);
    return Scaffold(appBar: AppBar(title: const Text('Profile')), body: content);
  }

  Widget _section(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(t, style: const TextStyle(color: AppColors.accentGreen, fontWeight: FontWeight.bold)),
  );

  Widget _drop(String label, String value, List<String> items, ValueChanged<String> onChanged) {
    final v = items.contains(value) ? value : items.first;
    return DropdownButtonFormField<String>(
      initialValue: v,
      decoration: InputDecoration(labelText: label),
      items: items.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
      onChanged: (x) { if (x != null) onChanged(x); },
    );
  }
}

