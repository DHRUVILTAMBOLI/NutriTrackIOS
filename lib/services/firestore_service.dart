import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/meal_record.dart';
import '../models/user_model.dart';

class FirestoreService {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  String? get uid => _auth.currentUser?.uid;

  Stream<UserModel?> userStream() {
    final id = uid;
    if (id == null) return const Stream.empty();
    return _db.collection('users').doc(id).snapshots().map((d) {
      if (!d.exists || d.data() == null) return null;
      return UserModel.fromMap(d.data()!);
    });
  }

  Future<UserModel?> getUser() async {
    final id = uid;
    if (id == null) return null;
    final d = await _db.collection('users').doc(id).get();
    if (!d.exists || d.data() == null) return null;
    return UserModel.fromMap(d.data()!);
  }

  Future<void> saveUser(UserModel user) async {
    await _db.collection('users').doc(user.uid).set(user.toMap(), SetOptions(merge: true));
  }

  Future<void> updateUserFields(Map<String, dynamic> data) async {
    final id = uid;
    if (id == null) return;
    await _db.collection('users').doc(id).set(data, SetOptions(merge: true));
  }

  Future<void> ensureUserDoc({required String name, required String email, String username = ''}) async {
    final id = uid;
    if (id == null) return;
    final ref = _db.collection('users').doc(id);
    final snap = await ref.get();
    if (!snap.exists) {
      await ref.set({
        'uid': id,
        'name': name,
        'username': username,
        'email': email,
        'dailyCalorieTarget': 2000,
        'dailyProteinTarget': 120,
        'subscriptionTier': 'Basic',
        'totalProteinEarned': 0,
        'walletBalance': 0.0,
        'rank': 'Bronze',
        'fitnessGoal': 'Maintenance',
        'friends': <String>[],
        'friendRequests': <String>[],
        'currentStreak': 0,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (username.isNotEmpty) {
        await _db.collection('usernames').doc(username.toLowerCase()).set({'uid': id});
      }
    } else {
      final updates = <String, dynamic>{'uid': id, 'email': email};
      if (name.isNotEmpty) updates['name'] = name;
      if (username.isNotEmpty) updates['username'] = username;
      await ref.set(updates, SetOptions(merge: true));
    }
  }

  Stream<List<MealRecord>> todayMealsStream(String date) {
    final id = uid;
    if (id == null) return const Stream.empty();
    return _db
        .collection('meals')
        .where('uid', isEqualTo: id)
        .where('date', isEqualTo: date)
        .snapshots()
        .map((s) {
          final list = s.docs.map((d) => MealRecord.fromMap(d.data(), id: d.id)).toList();
          list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          return list;
        });
  }

  Stream<List<MealRecord>> historyStream() {
    final id = uid;
    if (id == null) return const Stream.empty();
    return _db
        .collection('meals')
        .where('uid', isEqualTo: id)
        .orderBy('timestamp', descending: true)
        .limit(300)
        .snapshots()
        .map((s) => s.docs.map((d) => MealRecord.fromMap(d.data(), id: d.id)).toList());
  }

  Future<List<MealRecord>> getMealsSince(int sinceMs) async {
    final id = uid;
    if (id == null) return [];
    final q = await _db
        .collection('meals')
        .where('uid', isEqualTo: id)
        .where('timestamp', isGreaterThanOrEqualTo: sinceMs)
        .get();
    final list = q.docs.map((d) => MealRecord.fromMap(d.data(), id: d.id)).toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }

  Future<void> addMeal(MealRecord meal) async {
    final ref = _db.collection('meals').doc();
    final m = MealRecord(
      mealId: ref.id,
      uid: meal.uid,
      date: meal.date,
      mealType: meal.mealType,
      foodName: meal.foodName,
      calories: meal.calories,
      protein: meal.protein,
      carbs: meal.carbs,
      fat: meal.fat,
      grams: meal.grams,
      fiber: meal.fiber,
      vitaminC: meal.vitaminC,
      iron: meal.iron,
      calcium: meal.calcium,
      imageUrl: meal.imageUrl,
      timestamp: meal.timestamp,
    );
    await ref.set(m.toMap());
    await _awardProtein(meal.protein, meal.date);
  }

  Future<void> _awardProtein(int protein, String date) async {
    final id = uid;
    if (id == null || protein <= 0) return;
    final userRef = _db.collection('users').doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(userRef);
      final data = snap.data() ?? {};
      final total = (data['totalProteinEarned'] ?? 0) as int;
      final wallet = ((data['walletBalance'] ?? 0) as num).toDouble();
      final lastTrackDate = (data['lastTrackDate'] ?? '') as String;
      int streak = (data['currentStreak'] ?? 0) as int;
      int todayProtein = (data['proteinEarnedToday'] ?? 0) as int;

      final prevDate = DateTime.tryParse(lastTrackDate);
      final thisDate = DateTime.tryParse(date);
      int diffDays = -1;
      if (prevDate != null && thisDate != null) {
        final a = DateTime(prevDate.year, prevDate.month, prevDate.day);
        final b = DateTime(thisDate.year, thisDate.month, thisDate.day);
        diffDays = b.difference(a).inDays;
      }
      int newTotalBase = total;
      if (diffDays == 1) {
        streak += 1;
      } else if (diffDays == 0) {
        // same day
      } else if (diffDays > 1) {
        streak = 1;
        final missedDays = diffDays - 1;
        final penalty = missedDays * 100;
        newTotalBase = (total - penalty).clamp(0, 1 << 30);
      } else {
        streak = 1;
      }
      if (diffDays != 0) todayProtein = 0;

      final remainingQuota = (200 - todayProtein).clamp(0, 200);
      final earnable = protein.clamp(0, remainingQuota);
      final newTotal = newTotalBase + earnable;
      var newWallet = wallet + (earnable / 10.0);
      todayProtein += earnable;
      if (diffDays == 1 && streak > 0 && streak % 7 == 0) {
        newWallet += 10.0;
      }

      tx.set(userRef, {
        'totalProteinEarned': newTotal,
        'walletBalance': newWallet,
        'rank': UserModel.calculateRank(newTotal),
        'lastTrackDate': date,
        'currentStreak': streak,
        'proteinEarnedToday': todayProtein,
      }, SetOptions(merge: true));
    });
  }

  Future<void> deleteMeal(MealRecord meal) async {
    final id = uid;
    if (id == null || meal.mealId.isEmpty) return;
    final mealRef = _db.collection('meals').doc(meal.mealId);
    final userRef = _db.collection('users').doc(id);
    await _db.runTransaction((tx) async {
      final userSnap = await tx.get(userRef);
      final data = userSnap.data() ?? {};
      final total = (data['totalProteinEarned'] ?? 0) as int;
      final wallet = ((data['walletBalance'] ?? 0) as num).toDouble();
      final newTotal = (total - meal.protein).clamp(0, 1 << 30);
      final newWallet = (wallet - (meal.protein / 10.0)).clamp(0.0, double.infinity);
      tx.update(userRef, {
        'totalProteinEarned': newTotal,
        'walletBalance': newWallet,
        'rank': UserModel.calculateRank(newTotal),
      });
      tx.delete(mealRef);
    });
  }

  Stream<int> waterStream(String date) {
    final id = uid;
    if (id == null) return const Stream.empty();
    final docId = '${id}_$date';
    return _db.collection('water').doc(docId).snapshots().map((d) {
      if (!d.exists) return 0;
      return ((d.data()?['consumed'] ?? 0) as num).toInt();
    });
  }

  Future<void> updateWater(String date, int delta) async {
    final id = uid;
    if (id == null) return;
    final docId = '${id}_$date';
    final ref = _db.collection('water').doc(docId);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(ref);
      final current = ((snap.data()?['consumed'] ?? 0) as num).toInt();
      final next = (current + delta).clamp(0, 500);
      tx.set(ref, {'uid': id, 'date': date, 'consumed': next}, SetOptions(merge: true));
    });
  }

  // Friends
  Future<UserModel?> findUserByUsername(String username) async {
    final uname = username.trim().toLowerCase().replaceAll('@', '');
    if (uname.isEmpty) return null;
    final map = await _db.collection('usernames').doc(uname).get();
    String? targetUid = map.data()?['uid'] as String?;
    if (targetUid == null) {
      final q = await _db.collection('users').where('username', isEqualTo: uname).limit(1).get();
      if (q.docs.isNotEmpty) targetUid = q.docs.first.id;
    }
    if (targetUid == null) return null;
    final doc = await _db.collection('users').doc(targetUid).get();
    if (!doc.exists || doc.data() == null) return null;
    return UserModel.fromMap(doc.data()!);
  }

  Future<List<UserModel>> getUsersByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final out = <UserModel>[];
    for (var i = 0; i < ids.length; i += 10) {
      final chunk = ids.sublist(i, (i + 10).clamp(0, ids.length));
      final q = await _db.collection('users').where(FieldPath.documentId, whereIn: chunk).get();
      for (final d in q.docs) {
        if (d.data().isNotEmpty) out.add(UserModel.fromMap(d.data()));
      }
    }
    return out;
  }

  Future<void> sendFriendRequest(String targetUid) async {
    final me = uid;
    if (me == null || me == targetUid) return;
    await _db.collection('users').doc(targetUid).set({
      'friendRequests': FieldValue.arrayUnion([me])
    }, SetOptions(merge: true));
  }

  Future<void> acceptFriendRequest(String senderUid) async {
    final me = uid;
    if (me == null) return;
    await _db.collection('users').doc(me).set({
      'friendRequests': FieldValue.arrayRemove([senderUid]),
      'friends': FieldValue.arrayUnion([senderUid])
    }, SetOptions(merge: true));
    await _db.collection('users').doc(senderUid).set({
      'friends': FieldValue.arrayUnion([me])
    }, SetOptions(merge: true));
  }

  Future<void> declineFriendRequest(String senderUid) async {
    final me = uid;
    if (me == null) return;
    await _db.collection('users').doc(me).set({
      'friendRequests': FieldValue.arrayRemove([senderUid])
    }, SetOptions(merge: true));
  }

  Future<void> requestWithdrawal({required String upiId, required int amount}) async {
    final id = uid;
    if (id == null) return;
    final userRef = _db.collection('users').doc(id);
    await _db.runTransaction((tx) async {
      final snap = await tx.get(userRef);
      final data = snap.data() ?? {};
      final wallet = ((data['walletBalance'] ?? 0) as num).toDouble();
      if (amount < 500 || amount > wallet) throw Exception('Invalid amount');
      tx.update(userRef, {'walletBalance': wallet - amount, 'upiId': upiId});
    });
    await _db.collection('withdrawal_requests').add({
      'uid': id,
      'upiId': upiId,
      'amount': amount,
      'status': 'completed',
      'demo_mode': true,
      'createdAt': DateTime.now().millisecondsSinceEpoch,
    });
  }
}
