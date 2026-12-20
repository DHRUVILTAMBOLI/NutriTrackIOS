import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';

class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  String _tier = 'Basic';
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) { Navigator.pop(context); return; }
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!mounted) return;
    setState(() { _tier = doc.data()?['subscriptionTier'] ?? 'Basic'; _loading = false; });
  }

  Future<void> _openPlay() async {
    final uri = Uri.parse('https://play.google.com/store/account/subscriptions');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(title: const Text('Subscription')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Unlock AI tools, progress reports and real-money withdrawals.', style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 18),
          _plan('Basic', 'Free', const ['Meal logging', 'Dashboard & widgets', 'Hydration reminders', 'Leaderboard'], false),
          const SizedBox(height: 12),
          _plan('Pro', '\u20b9399 / month', const ['Recipe Analyzer', 'CSV export', 'Micronutrients', 'UPI withdrawals'], _tier == 'Pro'),
          const SizedBox(height: 12),
          _plan('Premium', '\u20b93999 / year', const ['Everything in Pro', 'AI Dietitian', 'Weekly progress reports', 'Priority support'], _tier == 'Premium'),
          const SizedBox(height: 20),
          OutlinedButton.icon(onPressed: _openPlay, icon: const Icon(Icons.open_in_new), label: const Text('Manage in Google Play')),
          const SizedBox(height: 12),
          const Text('Purchases are processed securely by Google Play. Subscription status syncs from your account.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _plan(String name, String price, List<String> features, bool current) {
    return Card(
      color: current ? AppColors.accentGreen.withValues(alpha: 0.12) : AppColors.cardDark,
      child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const Spacer(),
          if (current) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: AppColors.accentGreen, borderRadius: BorderRadius.circular(20)), child: const Text('CURRENT', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 6),
        Text(price, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        ...features.map((f) => Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(children: [const Icon(Icons.check_circle_outline, size: 16, color: AppColors.accentGreen), const SizedBox(width: 8), Text(f)]))),
      ])),
    );
  }
}
