class MealRecord {
  final String mealId;
  final String uid;
  final String date; // yyyy-MM-dd
  final String mealType;
  final String foodName;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final int grams;
  final int fiber;
  final int vitaminC;
  final int iron;
  final int calcium;
  final String imageUrl;
  final int timestamp;

  const MealRecord({
    required this.mealId,
    required this.uid,
    required this.date,
    required this.mealType,
    required this.foodName,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.grams = 0,
    this.fiber = 0,
    this.vitaminC = 0,
    this.iron = 0,
    this.calcium = 0,
    this.imageUrl = '',
    required this.timestamp,
  });

  factory MealRecord.fromMap(Map<String, dynamic> m, {String? id}) {
    return MealRecord(
      mealId: (m['mealId'] ?? id ?? '') as String,
      uid: (m['uid'] ?? '') as String,
      date: (m['date'] ?? '') as String,
      mealType: (m['mealType'] ?? 'Snack') as String,
      foodName: (m['foodName'] ?? '') as String,
      calories: (m['calories'] ?? 0) as int,
      protein: (m['protein'] ?? 0) as int,
      carbs: (m['carbs'] ?? 0) as int,
      fat: (m['fat'] ?? 0) as int,
      grams: (m['grams'] ?? 0) as int,
      fiber: (m['fiber'] ?? 0) as int,
      vitaminC: (m['vitaminC'] ?? 0) as int,
      iron: (m['iron'] ?? 0) as int,
      calcium: (m['calcium'] ?? 0) as int,
      imageUrl: (m['imageUrl'] ?? '') as String,
      timestamp: (m['timestamp'] ?? 0) as int,
    );
  }

  Map<String, dynamic> toMap() => {
        'mealId': mealId,
        'uid': uid,
        'date': date,
        'mealType': mealType,
        'foodName': foodName,
        'calories': calories,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'grams': grams,
        'fiber': fiber,
        'vitaminC': vitaminC,
        'iron': iron,
        'calcium': calcium,
        'imageUrl': imageUrl,
        'timestamp': timestamp,
      };
}
