import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import 'login_screen.dart';
import 'subscription_screen.dart';

class SettingsScreen extends StatefulWidget {
  final bool embedded;
  const SettingsScreen({super.key, this.embedded = false});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notifications = true;

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (r) => false);
  }

  void _help() {
    showDialog<void>(
      context: context,
      builder: (ctx) => const AlertDialog(
        title: Text('Help & FAQ'),
        content: SingleChildScrollView(child: Text(
          'Q: How does the wallet work?\nA: You earn ₹1 for every 10g of protein logged, up to ₹200 per day.\n\n'
          'Q: Why did an AI scan fail?\nA: Check your internet connection and try again. If rate limited, wait 1 minute.\n\n'
          'Q: How do I unlock AI tools?\nA: Upgrade to Pro or Premium in the Plans screen.'
        )),
      ),
    );
  }

  Future<void> _report() async {
    final uri = Uri.parse('mailto:cektroe@gmail.com?subject=NutriTrack%20Support&body=Issue%20details:');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete account'),
        content: const Text('This permanently deletes your NutriTrack data. Continue?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok != true) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final uid = user.uid;
    try {
      final profile = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final username = profile.data()?['username'];
      if (username != null && username.toString().isNotEmpty) {
        await FirebaseFirestore.instance.collection('usernames').doc(username.toString()).delete();
      }
      await FirebaseFirestore.instance.collection('users').doc(uid).delete();
      await user.delete();
      await _logout();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $e. Please re-login and retry.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final body = ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Settings', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Card(child: Column(children: [
          SwitchListTile(
            secondary: const Icon(Icons.notifications_outlined, color: AppColors.accentGreen),
            title: const Text('Notifications'),
            subtitle: const Text('Hydration and meal reminders'),
            value: _notifications,
            onChanged: (v) => setState(() => _notifications = v),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.workspace_premium_outlined, color: AppColors.gold),
            title: const Text('Plans & Subscription'),
            subtitle: const Text('View Basic, Pro and Premium benefits'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionScreen())),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.help_outline, color: AppColors.accentGreen),
            title: const Text('Help & FAQ'),
            onTap: _help,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.report_problem_outlined, color: AppColors.accentGreen),
            title: const Text('Report an issue'),
            onTap: _report,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.info_outline, color: AppColors.accentGreen),
            title: const Text('About NutriTrack'),
            subtitle: const Text('Version 2.0.8 (Flutter port)'),
            onTap: () => showAboutDialog(context: context, applicationName: 'NutriTrack', applicationVersion: '2.0.8', applicationLegalese: '© Cektro'),
          ),
        ])),
        const SizedBox(height: 14),
        Card(child: Column(children: [
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.danger),
            title: const Text('Log out', style: TextStyle(color: AppColors.danger)),
            onTap: _logout,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined, color: AppColors.danger),
            title: const Text('Delete account', style: TextStyle(color: AppColors.danger)),
            onTap: _deleteAccount,
          ),
        ])),
        const SizedBox(height: 24),
        const Text('Nutrition tracking, hydration, AI meal tools, leaderboard rewards and subscriptions.', style: TextStyle(color: AppColors.textSecondary, fontSize: 12), textAlign: TextAlign.center),
      ],
    );
    if (widget.embedded) return SafeArea(child: body);
    return Scaffold(appBar: AppBar(title: const Text('Settings')), body: body);
  }
}
