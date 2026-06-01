import 'dart:convert';
import 'dart:math';
import 'package:camera/camera.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../providers/active_meal_provider.dart';

class FoodAnalysisService {
  final Ref _ref;

  FoodAnalysisService(this._ref);

  /// Analyzes a food plate image using Gemini 1.5 Flash.
  /// Handles both actual API communication and robust simulation modes.
  Future<void> analyzeFoodPlate(XFile imageFile, {
    required String customApiKey,
    required bool forceSimulate,
    String? mockFoodLabel,
  }) async {
    final activeNotifier = _ref.read(activeMealProvider.notifier);

    // Premium predefined list of meals to present realistic predictions during simulation
    final List<Map<String, dynamic>> mockMeals = [
      {'foodLabel': 'Spaghetti Carbonara', 'weightInGrams': 350.0, 'calories': 620.0},
      {'foodLabel': 'Grilled Chicken Salad', 'weightInGrams': 300.0, 'calories': 340.0},
      {'foodLabel': 'Avocado Toast & Poached Egg', 'weightInGrams': 220.0, 'calories': 410.0},
      {'foodLabel': 'Pan-Seared Salmon & Quinoa', 'weightInGrams': 400.0, 'calories': 550.0},
      {'foodLabel': 'Beef Ribeye with Asparagus', 'weightInGrams': 450.0, 'calories': 780.0},
      {'foodLabel': 'Greek Yogurt Berry Parfait', 'weightInGrams': 250.0, 'calories': 270.0},
      {'foodLabel': 'Chicken Curry with Basmati Rice', 'weightInGrams': 480.0, 'calories': 690.0},
      {'foodLabel': 'Stir-Fried Tofu & Mixed Veggies', 'weightInGrams': 380.0, 'calories': 390.0},
    ];

    if (forceSimulate || customApiKey.trim().isEmpty) {
      // Simulate real-world API network delay
      await Future.delayed(const Duration(milliseconds: 1500));
      
      // Match the mock target if a specific carousel item was selected
      Map<String, dynamic> selectedMock;
      if (mockFoodLabel != null) {
        selectedMock = mockMeals.firstWhere(
          (m) => m['foodLabel'].toString().toLowerCase().contains(mockFoodLabel.toLowerCase()),
          orElse: () => mockMeals.first,
        );
      } else {
        selectedMock = mockMeals[Random().nextInt(mockMeals.length)];
      }

      activeNotifier.setScannedMeal(
        selectedMock['foodLabel'] as String,
        selectedMock['weightInGrams'] as double,
        selectedMock['calories'] as double,
      );
      return;
    }

    try {
      final bytes = await imageFile.readAsBytes();
      
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: customApiKey.trim(),
      );

      String prompt = 'Analyze this food plate photo. Identify the main dish, '
          'estimate its weight in grams based on average portions, and calculate its estimated total calories. ';

      if (mockFoodLabel != null) {
        prompt += 'Note: If this image is a simulated 1x1 placeholder, recognize and analyze it as a plate of: "$mockFoodLabel". ';
      }

      prompt += 'Return the response strictly as a minified JSON object with no markdown wrappers or formatting blocks, '
          'matching exactly this JSON schema format: {"foodLabel": "string", "weightInGrams": number, "calories": number}';

      final content = [
        Content.multi([
          TextPart(prompt),
          DataPart('image/jpeg', bytes),
        ])
      ];

      final response = await model.generateContent(content);
      final responseText = response.text;

      if (responseText == null || responseText.trim().isEmpty) {
        throw Exception('Zero byte empty response received from Gemini service.');
      }

      // Robust JSON extraction layer in case Gemini ignores instructions and includes markdown wrappers
      String cleanedJson = responseText.trim();
      if (cleanedJson.contains('```')) {
        // Find the first and last indices of curly braces to isolate the pure JSON block
        final int startIndex = cleanedJson.indexOf('{');
        final int endIndex = cleanedJson.lastIndexOf('}');
        if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
          cleanedJson = cleanedJson.substring(startIndex, endIndex + 1);
        } else {
          // Fallback stripping
          cleanedJson = cleanedJson
              .replaceAll(RegExp(r'^```json\s*'), '')
              .replaceAll(RegExp(r'^```\s*'), '')
              .replaceAll(RegExp(r'\s*```$'), '')
              .trim();
        }
      }

      final Map<String, dynamic> data = json.decode(cleanedJson) as Map<String, dynamic>;
      
      final String foodLabel = data['foodLabel']?.toString() ?? 'Scanned Meal';
      final double weightInGrams = (data['weightInGrams'] as num?)?.toDouble() ?? 300.0;
      final double calories = (data['calories'] as num?)?.toDouble() ?? 450.0;

      activeNotifier.setScannedMeal(foodLabel, weightInGrams, calories);
    } catch (e) {
      // In case of exceptions (e.g., invalid API keys, rate caps, offline errors),
      // we log the stack trace and fallback gracefully to simulation so the user experience is uninterrupted.
      print('StereoDiet Service Exception: $e. Gracefully invoking offline fallback.');
      
      await Future.delayed(const Duration(milliseconds: 1200));
      final randomMeal = mockMeals[Random().nextInt(mockMeals.length)];
      
      activeNotifier.setScannedMeal(
        '${randomMeal['foodLabel']} (Simulated Fallback)',
        randomMeal['weightInGrams'] as double,
        randomMeal['calories'] as double,
      );
    }
  }
}

final foodAnalysisServiceProvider = Provider<FoodAnalysisService>((ref) {
  return FoodAnalysisService(ref);
});
