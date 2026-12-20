import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'subscription_screen.dart';

class RankScreen extends StatelessWidget {
  final FirestoreService svc;
  final bool embedded;
  const RankScreen({super.key, required this.svc, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final body = StreamBuilder<UserModel?>(
      stream: svc.userStream(),
      builder: (context, snap) {
        final user = snap.data;
        if (user == null) return const Center(child: CircularProgressIndicator());
        final rank = user.rank;
        final total = user.totalProteinEarned;
        final progress = _progress(total);
        final next = _nextTarget(total);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Rank & Wallet', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(children: [
                  Text(UserModel.rankBadge(rank), style: const TextStyle(fontSize: 56)),
                  const SizedBox(height: 8),
                  Text(rank, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: AppColors.accentGreen)),
                  const SizedBox(height: 6),
                  Text('$total g protein earned (lifetime)', style: const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: progress / 100.0, minHeight: 10, backgroundColor: AppColors.cardDarker, valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accentGreen)),
                  ),
                  const SizedBox(height: 8),
                  Text(next == null ? 'Max rank reached!' : '$progress% to next rank ($next g)',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: AppColors.gold.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.account_balance_wallet, color: AppColors.gold)),
                title: const Text('Wallet Balance'),
                subtitle: const Text('Earn ₹1 per 10g protein logged'),
                trailing: Text('₹${user.walletBalance.toStringAsFixed(0)}', style: const TextStyle(color: AppColors.gold, fontSize: 20, fontWeight: FontWeight.bold)),
                onTap: () => _showWithdraw(context, user),
              ),
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.orange.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.local_fire_department, color: Colors.orangeAccent)),
                title: const Text('Current Streak'),
                subtitle: const Text('Keep logging daily to grow your streak'),
                trailing: Text('${user.currentStreak} days', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Rank tiers', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            _tier('🥉 Bronze', '0 - 499 g', rank == 'Bronze'),
            _tier('🥈 Silver', '500 - 1999 g', rank == 'Silver'),
            _tier('🥇 Gold', '2000 - 4999 g', rank == 'Gold'),
            _tier('💎 Diamond', '5000 - 9999 g', rank == 'Diamond'),
            _tier('👑 Legend', '10000+ g', rank == 'Legend'),
          ],
        );
      },
    );
    if (embedded) return SafeArea(child: body);
    return Scaffold(appBar: AppBar(title: const Text('Rank')), body: body);
  }

  void _showWithdraw(BuildContext context, UserModel user) {
    if (user.subscriptionTier == 'Basic') {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Upgrade required'),
          content: const Text('UPI withdrawals require an active Pro or Premium subscription.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            TextButton(onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionScreen()));
            }, child: const Text('View plans')),
          ],
        ),
      );
      return;
    }
    if (user.walletBalance < 500) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Minimum withdrawal is ₹500')));
      return;
    }
    final amountCtrl = TextEditingController(text: user.walletBalance.toStringAsFixed(0));
    final upiCtrl = TextEditingController(text: user.upiId);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Withdraw to UPI'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: amountCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (min ₹500)')),
          const SizedBox(height: 12),
          TextField(controller: upiCtrl, decoration: const InputDecoration(labelText: 'UPI ID (name@bank)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () async {
            final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
            final upi = upiCtrl.text.trim();
            if (amount < 500 || amount > user.walletBalance || !upi.contains('@')) {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid amount and UPI ID')));
              return;
            }
            try {
              await svc.requestWithdrawal(upiId: upi, amount: amount);
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal successful')));
            } catch (e) {
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Withdrawal failed: $e')));
            }
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('Withdraw')),
        ],
      ),
    );
  }

  static int _progress(int total) {
    if (total >= 10000) return 100;
    if (total >= 5000) return (((total - 5000) / 5000.0) * 100).round();
    if (total >= 2000) return (((total - 2000) / 3000.0) * 100).round();
    if (total >= 500) return (((total - 500) / 1500.0) * 100).round();
    return ((total / 500.0) * 100).round();
  }

  static int? _nextTarget(int total) {
    if (total >= 10000) return null;
    if (total >= 5000) return 10000;
    if (total >= 2000) return 5000;
    if (total >= 500) return 2000;
    return 500;
  }

  Widget _tier(String name, String range, bool active) {
    return Card(
      color: active ? AppColors.accentGreen.withValues(alpha: 0.15) : AppColors.cardDark,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        dense: true,
        title: Text(name, style: TextStyle(fontWeight: active ? FontWeight.bold : FontWeight.normal)),
        trailing: Text(range, style: const TextStyle(color: AppColors.textSecondary)),
        leading: active ? const Icon(Icons.check_circle, color: AppColors.accentGreen) : const Icon(Icons.circle_outlined, color: AppColors.textSecondary),
      ),
    );
  }
}
