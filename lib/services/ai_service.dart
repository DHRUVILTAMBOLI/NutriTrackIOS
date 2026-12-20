import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'api_key_manager.dart';

class AiService {
  static Future<Map<String, dynamic>?> analyzeFoodImage(Uint8List bytes) async {
    final b64 = base64Encode(bytes);
    final key = ApiKeyManager.geminiScan;
    if (key.isNotEmpty) {
      final res = await _geminiVision(key, b64,
          'Identify the exact food item or drink in this image. Estimate portion size and calculate nutrition. Reply ONLY JSON: {"foodName":"name","calories":0,"protein":0,"carbs":0,"fat":0,"grams":0,"fiber":0,"vitaminC":0,"iron":0,"calcium":0,"alternativeNames":["a","b"]}');
      if (res != null) return res;
    }
    final n = ApiKeyManager.nvidia;
    if (n.isNotEmpty) return _nvidiaVision(n, b64);
    throw Exception('No AI API key configured. Add keys in Firestore app_settings/apis_diet.');
  }

  static Future<Map<String, dynamic>?> _geminiVision(String key, String b64, String prompt) async {
    final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$key');
    final body = {
      'contents': [
        {
          'parts': [
            {'text': prompt},
            {'inlineData': {'mimeType': 'image/jpeg', 'data': b64}}
          ]
        }
      ],
      'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.2}
    };
    final r = await http.post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body);
    final text = j['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString() ?? '';
    return _parseJson(text);
  }

  static Future<Map<String, dynamic>?> _nvidiaVision(String key, String b64) async {
    final uri = Uri.parse('https://integrate.api.nvidia.com/v1/chat/completions');
    final body = {
      'model': 'meta/llama-3.2-11b-vision-instruct',
      'temperature': 0.2,
      'max_tokens': 500,
      'messages': [
        {
          'role': 'user',
          'content': [
            {'type': 'text', 'text': 'Identify food/drink in image. Reply ONLY JSON: {"foodName":"name","calories":0,"protein":0,"carbs":0,"fat":0,"grams":0,"fiber":0,"vitaminC":0,"iron":0,"calcium":0,"alternativeNames":["a","b"]}'},
            {'type': 'image_url', 'image_url': {'url': 'data:image/jpeg;base64,$b64'}}
          ]
        }
      ]
    };
    final r = await http.post(uri, headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $key'}, body: jsonEncode(body));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body);
    final text = j['choices']?[0]?['message']?['content']?.toString() ?? '';
    return _parseJson(text);
  }

  static Future<Map<String, dynamic>?> analyzeRecipe(String recipe) async {
    final prompt = 'Analyze this recipe and estimate total macros for the whole batch. Reply ONLY JSON: {"foodName":"name","calories":0,"protein":0,"carbs":0,"fat":0,"fiber":0,"vitaminC":0,"iron":0,"calcium":0}. Recipe: $recipe';
    return _textPrompt(prompt, preferRecipe: true);
  }

  static Future<String> generateDietPlan({
    required String goal,
    required int calories,
    required int protein,
    required String dietPreference,
    required String budgetTier,
    required String fastingType,
    required String fastingFrequency,
  }) async {
    final prompt = '''Act as an elite clinical dietitian. Generate a professional 7-day diet plan.
Client goal: $goal
Daily calories: $calories kcal
Daily protein: ${protein}g
Diet preference: $dietPreference
Budget tier: $budgetTier
Fasting type: $fastingType
Fasting frequency: $fastingFrequency

CRITICAL: No workout plans. Nutrition only.
Format clearly with Day 1-7, meals (Breakfast, Mid-morning, Lunch, Evening, Dinner), portions in grams, kcal/protein per meal, daily totals, hydration tips, and foods to prioritize/minimize.''';
    final text = await _textPromptRaw(prompt, preferDiet: true);
    return text ?? 'Failed to generate plan.';
  }

  static Future<String> generateProgressReport({
    required String goal,
    required String mealsSummary,
    required int totalCals,
    required int mealCount,
    required String fastingFrequency,
    required String fastingType,
  }) async {
    final fasting = (fastingFrequency.isNotEmpty && fastingFrequency != 'None')
        ? 'Fasting regimen: $fastingFrequency, rule: $fastingType.'
        : 'No fasting regimen.';
    final prompt = '''Act as a tough but encouraging dietitian. Review last 7 days meals for goal: $goal.
$fasting
Meals logged: $mealCount, total calories: $totalCals kcal.
Meals:
$mealsSummary

Give a concise weekly progress report. Grade A-F. Mention adherence and 3 actionable tips. No markdown bold.''';
    final text = await _textPromptRaw(prompt, preferDiet: true);
    return text ?? 'Failed to generate report.';
  }

  static Future<Map<String, dynamic>?> _textPrompt(String prompt, {bool preferRecipe = false, bool preferDiet = false}) async {
    final text = await _textPromptRaw(prompt, preferRecipe: preferRecipe, preferDiet: preferDiet);
    if (text == null) return null;
    return _parseJson(text);
  }

  static Future<String?> _textPromptRaw(String prompt, {bool preferRecipe = false, bool preferDiet = false}) async {
    final geminiKey = preferRecipe ? ApiKeyManager.geminiRecipe : (preferDiet ? ApiKeyManager.geminiDiet : ApiKeyManager.geminiDiet);
    if (geminiKey.isNotEmpty) {
      final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$geminiKey');
      final body = {'contents': [{'parts': [{'text': prompt}]}], 'generationConfig': {'temperature': 0.2}};
      final r = await http.post(uri, headers: {'Content-Type': 'application/json'}, body: jsonEncode(body));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body);
        return j['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString();
      }
    }
    final n = ApiKeyManager.nvidia;
    if (n.isNotEmpty) {
      final uri = Uri.parse('https://integrate.api.nvidia.com/v1/chat/completions');
      final body = {
        'model': 'nvidia/llama-3.1-nemotron-nano-8b-v1',
        'temperature': 0.2,
        'max_tokens': 2500,
        'messages': [{'role': 'user', 'content': prompt}]
      };
      final r = await http.post(uri, headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $n'}, body: jsonEncode(body));
      if (r.statusCode == 200) {
        final j = jsonDecode(r.body);
        return j['choices']?[0]?['message']?['content']?.toString();
      }
    }
    return null;
  }

  static Map<String, dynamic>? _parseJson(String text) {
    var t = text.trim();
    if (t.startsWith('```')) t = t.replaceAll(RegExp(r'^```[a-zA-Z]*\s*'), '').replaceAll(RegExp(r'\s*```$'), '');
    final start = t.indexOf('{');
    final end = t.lastIndexOf('}');
    if (start == -1 || end == -1 || end <= start) return null;
    try {
      return jsonDecode(t.substring(start, end + 1)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
