import 'package:cloud_firestore/cloud_firestore.dart';

class ApiKeyManager {
  static String? _geminiScan;
  static String? _geminiDiet;
  static String? _geminiRecipe;
  static String? _nvidia;

  static Future<void> load() async {
    try {
      final doc = await FirebaseFirestore.instance.collection('app_settings').doc('apis_diet').get();
      final data = doc.data();
      if (data == null) return;
      String general = '';
      for (final entry in data.entries) {
        final key = entry.key.toLowerCase().trim();
        final val = (entry.value ?? '').toString().trim();
        if (val.isEmpty || val.toLowerCase() == 'null') continue;
        if (key.contains('nvidia') || key == 'nvapi' || key.contains('llama')) {
          _nvidia = val;
        } else if (key.contains('diet')) {
          _geminiDiet = val;
        } else if (key.contains('scan')) {
          _geminiScan = val;
        } else if (key.contains('recipe')) {
          _geminiRecipe = val;
        } else if (key.contains('gemini') || key == 'api_key' || key == 'apikey' || key == 'key') {
          general = val;
        }
      }
      _geminiDiet ??= general.isNotEmpty ? general : null;
      _geminiScan ??= general.isNotEmpty ? general : null;
      _geminiRecipe ??= general.isNotEmpty ? general : null;
    } catch (_) {}
  }

  static String get geminiScan => _geminiScan ?? '';
  static String get geminiDiet => _geminiDiet ?? '';
  static String get geminiRecipe => _geminiRecipe ?? '';
  static String get nvidia => _nvidia ?? '';
}
