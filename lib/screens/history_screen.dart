import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/meal_record.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

class HistoryScreen extends StatelessWidget {
  final FirestoreService svc;
  final bool embedded;
  const HistoryScreen({super.key, required this.svc, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final body = StreamBuilder<List<MealRecord>>(
      stream: svc.historyStream(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final meals = snap.data ?? [];
        if (meals.isEmpty) {
          return const Center(child: Text('No meals logged yet', style: TextStyle(color: AppColors.textSecondary)));
        }
        // group by date
        final Map<String, List<MealRecord>> grouped = {};
        for (final m in meals) {
          grouped.putIfAbsent(m.date, () => []).add(m);
        }
        final dates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: dates.length,
          itemBuilder: (context, i) {
            final date = dates[i];
            final items = grouped[date]!;
            final totalCal = items.fold<int>(0, (s, m) => s + m.calories);
            final totalP = items.fold<int>(0, (s, m) => s + m.protein);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(children: [
                    Expanded(child: Text(_prettyDate(date), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                    Text('$totalCal kcal • ${totalP}g P', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                  ]),
                ),
                ...items.map((m) => _MealTile(meal: m, onDelete: () => _confirmDelete(context, m))),
              ],
            );
          },
        );
      },
    );

    if (embedded) {
      return SafeArea(child: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(20, 16, 20, 4), child: Row(children: [
          const Expanded(child: Text('History', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
          StreamBuilder<UserModel?>(
            stream: svc.userStream(),
            builder: (context, snap) {
              final u = snap.data;
              if (u == null || (u.subscriptionTier != 'Pro' && u.subscriptionTier != 'Premium')) return const SizedBox.shrink();
              return IconButton(icon: const Icon(Icons.file_download_outlined), tooltip: 'Export CSV', onPressed: () => _export(context));
            },
          ),
        ])),
        Expanded(child: body),
      ]));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('History'), actions: [StreamBuilder<UserModel?>(
        stream: svc.userStream(),
        builder: (context, snap) {
          final u = snap.data;
          if (u == null || (u.subscriptionTier != 'Pro' && u.subscriptionTier != 'Premium')) return const SizedBox.shrink();
          return IconButton(icon: const Icon(Icons.file_download_outlined), onPressed: () => _export(context));
        },
      )]),
      body: body,
    );
  }

  void _export(BuildContext context) async {
    final data = await svc.historyStream().first;
    if (!context.mounted) return;
    if (data.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No data to export')));
      return;
    }
    final buffer = StringBuffer('Date,Meal Type,Food Name,Calories,Protein,Carbs,Fat,Fiber,Vitamin C,Iron,Calcium\n');
    for (final m in data) {
      buffer.writeln('${m.date},${m.mealType},"${m.foodName.replaceAll('"', '""')}",${m.calories},${m.protein},${m.carbs},${m.fat},${m.fiber},${m.vitaminC},${m.iron},${m.calcium}');
    }
    await Share.share(buffer.toString(), subject: 'NutriTrack meal export');
  }

  String _prettyDate(String iso) {
    try {
      final d = DateTime.parse(iso);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final that = DateTime(d.year, d.month, d.day);
      if (that == today) return 'Today';
      if (that == today.subtract(const Duration(days: 1))) return 'Yesterday';
      return DateFormat('EEE, d MMM yyyy').format(d);
    } catch (_) {
      return iso;
    }
  }

  void _confirmDelete(BuildContext context, MealRecord m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete meal'),
        content: Text('Delete "${m.foodName}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete', style: TextStyle(color: AppColors.danger))),
        ],
      ),
    );
    if (ok == true) {
      await svc.deleteMeal(m);
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Meal deleted')));
    }
  }
}

class _MealTile extends StatelessWidget {
  final MealRecord meal;
  final VoidCallback onDelete;
  const _MealTile({required this.meal, required this.onDelete});

  IconData _icon() {
    switch (meal.mealType) {
      case 'Breakfast': return Icons.wb_sunny_outlined;
      case 'Lunch': return Icons.lunch_dining_outlined;
      case 'Dinner': return Icons.nightlight_outlined;
      default: return Icons.cookie_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(_icon(), color: AppColors.accentGreen),
        title: Text(meal.foodName, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${meal.mealType} • ${meal.calories} kcal • P ${meal.protein}g  C ${meal.carbs}g  F ${meal.fat}g',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        trailing: IconButton(icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary), onPressed: onDelete),
      ),
    );
  }
}
