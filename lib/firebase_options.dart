import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return web;
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCkN5t5JmL5JedUT6YVwtqC1w4tQtj9ozQ',
    appId: '1:299939049152:android:ffa9be242846bafdab0725',
    messagingSenderId: '299939049152',
    projectId: 'nutritiontracker-301e1',
    storageBucket: 'nutritiontracker-301e1.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCkN5t5JmL5JedUT6YVwtqC1w4tQtj9ozQ',
    appId: '1:299939049152:ios:0000000000000000000000',
    messagingSenderId: '299939049152',
    projectId: 'nutritiontracker-301e1',
    storageBucket: 'nutritiontracker-301e1.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCkN5t5JmL5JedUT6YVwtqC1w4tQtj9ozQ',
    appId: '1:299939049152:web:0000000000000000000000',
    messagingSenderId: '299939049152',
    projectId: 'nutritiontracker-301e1',
    storageBucket: 'nutritiontracker-301e1.firebasestorage.app',
    authDomain: 'nutritiontracker-301e1.firebaseapp.com',
  );
}
