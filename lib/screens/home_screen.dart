import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/meal_record.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import 'add_meal_screen.dart';
import 'diet_plan_screen.dart';
import 'friends_screen.dart';
import 'history_screen.dart';
import 'profile_screen.dart';
import 'progress_report_screen.dart';
import 'rank_screen.dart';
import 'recipe_analyzer_screen.dart';
import 'settings_screen.dart';
import 'subscription_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _svc = FirestoreService();
  int _tab = 0;

  String get _today => DateFormat('yyyy-MM-dd').format(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final pages = [
      _Dashboard(svc: _svc, today: _today, onAdd: _openAdd),
      HistoryScreen(svc: _svc, embedded: true),
      RankScreen(svc: _svc, embedded: true),
      FriendsScreen(svc: _svc),
      ProfileScreen(svc: _svc, embedded: true),
      SettingsScreen(embedded: true),
    ];
    return Scaffold(
      body: pages[_tab],
      floatingActionButton: _tab == 0
          ? FloatingActionButton(
              backgroundColor: AppColors.accentGreen,
              onPressed: _openAdd,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.emoji_events_outlined), label: 'Rank'),
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Friends'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.settings_outlined), label: 'Settings'),
        ],
      ),
    );
  }

  void _openAdd() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => AddMealScreen(svc: _svc, today: _today)));
  }
}

class _Dashboard extends StatelessWidget {
  final FirestoreService svc;
  final String today;
  final VoidCallback onAdd;
  const _Dashboard({required this.svc, required this.today, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: StreamBuilder<UserModel?>(
        stream: svc.userStream(),
        builder: (context, userSnap) {
          final user = userSnap.data;
          final name = (user?.name.isNotEmpty == true) ? user!.name : 'there';
          final targetCal = user?.dailyCalorieTarget ?? 2000;
          final targetProtein = user?.dailyProteinTarget ?? 120;
          final rank = user?.rank ?? 'Bronze';
          final wallet = user?.walletBalance ?? 0;
          return StreamBuilder<List<MealRecord>>(
            stream: svc.todayMealsStream(today),
            builder: (context, mealSnap) {
              final meals = mealSnap.data ?? [];
              final consumedCal = meals.fold<int>(0, (s, m) => s + m.calories);
              final consumedProtein = meals.fold<int>(0, (s, m) => s + m.protein);
              int b = 0, l = 0, d = 0, s = 0;
              for (final m in meals) {
                switch (m.mealType) {
                  case 'Breakfast': b += m.calories; break;
                  case 'Lunch': l += m.calories; break;
                  case 'Dinner': d += m.calories; break;
                  default: s += m.calories;
                }
              }
              return StreamBuilder<int>(
                stream: svc.waterStream(today),
                builder: (context, waterSnap) {
                  final water = waterSnap.data ?? 0;
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('Welcome, $name!', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              const Text('Track your nutrition today', style: TextStyle(color: AppColors.textSecondary)),
                              const SizedBox(height: 6),
                              Text('Goal: ${user?.fitnessGoal ?? 'Maintenance'}',
                                  style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(14)),
                            child: Column(children: [
                              Text(UserModel.rankBadge(rank), style: const TextStyle(fontSize: 26)),
                              Text(rank, style: const TextStyle(color: AppColors.accentGreen, fontSize: 11, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text('₹${wallet.toStringAsFixed(0)}', style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.bold, fontSize: 13)),
                            ]),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      _CaloriesCard(consumed: consumedCal, target: targetCal),
                      const SizedBox(height: 14),
                      _MacroCard(
                        icon: Icons.fitness_center, iconColor: Colors.orangeAccent,
                        title: 'Protein', value: '$consumedProtein / $targetProtein g',
                        progress: targetProtein == 0 ? 0 : (consumedProtein / targetProtein).clamp(0, 1),
                        color: Colors.orangeAccent,
                      ),
                      const SizedBox(height: 14),
                      _WaterCard(consumed: water, onAdd: () => svc.updateWater(today, 1), onRemove: () => svc.updateWater(today, -1)),
                      const SizedBox(height: 20),
                      const Text('More Tools', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 3.2,
                        children: [
                          _tool(Icons.soup_kitchen_outlined, 'Recipe Analyzer', () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeAnalyzerScreen(svc: svc)))),
                          _tool(Icons.restaurant_menu, 'AI Dietitian', () => Navigator.push(context, MaterialPageRoute(builder: (_) => DietPlanScreen(svc: svc)))),
                          _tool(Icons.assessment_outlined, 'Progress Report', () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProgressReportScreen(svc: svc)))),
                          _tool(Icons.workspace_premium_outlined, 'Plans', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SubscriptionScreen()))),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Text("Today's Meals", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      _MealRow(label: 'Breakfast', kcal: b, icon: Icons.wb_sunny_outlined),
                      _MealRow(label: 'Lunch', kcal: l, icon: Icons.lunch_dining_outlined),
                      _MealRow(label: 'Dinner', kcal: d, icon: Icons.nightlight_outlined),
                      _MealRow(label: 'Snack', kcal: s, icon: Icons.cookie_outlined),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Log a meal')),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

extension _DashboardTools on _Dashboard {
  Widget _tool(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: AppColors.cardDark, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, color: AppColors.accentGreen, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
        ]),
      ),
    );
  }
}

class _CaloriesCard extends StatelessWidget {
  final int consumed;
  final int target;
  const _CaloriesCard({required this.consumed, required this.target});
  @override
  Widget build(BuildContext context) {
    final remaining = (target - consumed).clamp(0, 1 << 30);
    final progress = target == 0 ? 0.0 : (consumed / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.accentGreen, borderRadius: BorderRadius.circular(22)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.local_fire_department, color: Colors.white, size: 18), SizedBox(width: 8), Text("Today's Calories", style: TextStyle(color: Colors.white, fontSize: 15))]),
        const SizedBox(height: 8),
        Text('$consumed kcal', style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: Colors.white24, valueColor: const AlwaysStoppedAnimation<Color>(Colors.white)),
        ),
        const SizedBox(height: 8),
        Text('$remaining kcal remaining', style: const TextStyle(color: Color(0xFFDCFCE7))),
      ]),
    );
  }
}

class _MacroCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final double progress;
  final Color color;
  const _MacroCard({required this.icon, required this.iconColor, required this.title, required this.value, required this.progress, required this.color});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: iconColor)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: AppColors.cardDarker, valueColor: AlwaysStoppedAnimation<Color>(color))),
          ])),
        ]),
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  final int consumed;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const _WaterCard({required this.consumed, required this.onAdd, required this.onRemove});
  @override
  Widget build(BuildContext context) {
    final target = 8;
    final progress = (consumed / target).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.water_drop, color: Colors.blueAccent)),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Water', style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text('$consumed / $target glasses', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(value: progress, minHeight: 7, backgroundColor: AppColors.cardDarker, valueColor: const AlwaysStoppedAnimation<Color>(Colors.blueAccent))),
          ])),
          Column(children: [
            IconButton(onPressed: onAdd, icon: const Icon(Icons.add_circle, color: Colors.blueAccent)),
            IconButton(onPressed: consumed > 0 ? onRemove : null, icon: const Icon(Icons.remove_circle_outline)),
          ]),
        ]),
      ),
    );
  }
}

class _MealRow extends StatelessWidget {
  final String label;
  final int kcal;
  final IconData icon;
  const _MealRow({required this.label, required this.kcal, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icon, color: AppColors.accentGreen),
        title: Text(label),
        trailing: Text('$kcal kcal', style: const TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
      ),
    );
  }
}
