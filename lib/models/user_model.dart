class UserModel {
  final String uid;
  final String name;
  final String username;
  final String email;
  final String upiId;
  final int age;
  final String gender;
  final double heightCm;
  final double weightKg;
  final String activityLevel;
  final String fitnessGoal;
  final double targetWeightChangeKg;
  final int targetTimeframeDuration;
  final String targetTimeframeUnit;
  final int dailyCalorieTarget;
  final int dailyProteinTarget;
  final String subscriptionTier;
  final int totalProteinEarned;
  final double walletBalance;
  final String rank;
  final int currentStreak;
  final String lastTrackDate;
  final String fastingFrequency;
  final String fastingType;
  final List<String> friends;
  final List<String> friendRequests;

  const UserModel({
    required this.uid,
    this.name = '',
    this.username = '',
    this.email = '',
    this.upiId = '',
    this.age = 0,
    this.gender = '',
    this.heightCm = 0,
    this.weightKg = 0,
    this.activityLevel = '',
    this.fitnessGoal = 'Maintenance',
    this.targetWeightChangeKg = 0,
    this.targetTimeframeDuration = 0,
    this.targetTimeframeUnit = 'Weeks',
    this.dailyCalorieTarget = 2000,
    this.dailyProteinTarget = 120,
    this.subscriptionTier = 'Basic',
    this.totalProteinEarned = 0,
    this.walletBalance = 0,
    this.rank = 'Bronze',
    this.currentStreak = 0,
    this.lastTrackDate = '',
    this.fastingFrequency = 'None',
    this.fastingType = 'Standard',
    this.friends = const [],
    this.friendRequests = const [],
  });

  factory UserModel.fromMap(Map<String, dynamic> m) {
    return UserModel(
      uid: (m['uid'] ?? '') as String,
      name: (m['name'] ?? '') as String,
      username: (m['username'] ?? '') as String,
      email: (m['email'] ?? '') as String,
      upiId: (m['upiId'] ?? '') as String,
      age: (m['age'] ?? 0) as int,
      gender: (m['gender'] ?? '') as String,
      heightCm: ((m['heightCm'] ?? 0) as num).toDouble(),
      weightKg: ((m['weightKg'] ?? 0) as num).toDouble(),
      activityLevel: (m['activityLevel'] ?? '') as String,
      fitnessGoal: (m['fitnessGoal'] ?? 'Maintenance') as String,
      targetWeightChangeKg: ((m['targetWeightChangeKg'] ?? 0) as num).toDouble(),
      targetTimeframeDuration: (m['targetTimeframeDuration'] ?? 0) as int,
      targetTimeframeUnit: (m['targetTimeframeUnit'] ?? 'Weeks') as String,
      dailyCalorieTarget: (m['dailyCalorieTarget'] ?? 2000) as int,
      dailyProteinTarget: (m['dailyProteinTarget'] ?? 120) as int,
      subscriptionTier: (m['subscriptionTier'] ?? 'Basic') as String,
      totalProteinEarned: (m['totalProteinEarned'] ?? 0) as int,
      walletBalance: ((m['walletBalance'] ?? 0) as num).toDouble(),
      rank: (m['rank'] ?? 'Bronze') as String,
      currentStreak: (m['currentStreak'] ?? 0) as int,
      lastTrackDate: (m['lastTrackDate'] ?? '') as String,
      fastingFrequency: (m['fastingFrequency'] ?? 'None') as String,
      fastingType: (m['fastingType'] ?? 'Standard') as String,
      friends: List<String>.from((m['friends'] ?? const []) as List),
      friendRequests: List<String>.from((m['friendRequests'] ?? const []) as List),
    );
  }

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'name': name,
        'username': username,
        'email': email,
        'upiId': upiId,
        'age': age,
        'gender': gender,
        'heightCm': heightCm,
        'weightKg': weightKg,
        'activityLevel': activityLevel,
        'fitnessGoal': fitnessGoal,
        'targetWeightChangeKg': targetWeightChangeKg,
        'targetTimeframeDuration': targetTimeframeDuration,
        'targetTimeframeUnit': targetTimeframeUnit,
        'dailyCalorieTarget': dailyCalorieTarget,
        'dailyProteinTarget': dailyProteinTarget,
        'subscriptionTier': subscriptionTier,
        'totalProteinEarned': totalProteinEarned,
        'walletBalance': walletBalance,
        'rank': rank,
        'currentStreak': currentStreak,
        'lastTrackDate': lastTrackDate,
        'fastingFrequency': fastingFrequency,
        'fastingType': fastingType,
        'friends': friends,
        'friendRequests': friendRequests,
      };

  static String calculateRank(int totalProtein) {
    if (totalProtein >= 10000) return 'Legend';
    if (totalProtein >= 5000) return 'Diamond';
    if (totalProtein >= 2000) return 'Gold';
    if (totalProtein >= 500) return 'Silver';
    return 'Bronze';
  }

  static String rankBadge(String rank) {
    switch (rank) {
      case 'Legend':
        return '👑';
      case 'Diamond':
        return '💎';
      case 'Gold':
        return '🥇';
      case 'Silver':
        return '🥈';
      default:
        return '🥉';
    }
  }
}
