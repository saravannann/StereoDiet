import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../models/meal_log.dart';

class ActiveMealNotifier extends StateNotifier<MealLog?> {
  ActiveMealNotifier() : super(null);

  /// Initializes the scanned meal with dynamic `baseCaloriesPerGram`.
  void setScannedMeal(String label, double weight, double calories) {
    final double baseCalories = weight > 0 ? (calories / weight) : 0.0;
    state = MealLog(
      id: const Uuid().v4(),
      foodLabel: label,
      baseCaloriesPerGram: baseCalories,
      weightInGrams: weight,
      note: '',
      timestamp: DateTime.now(),
    );
  }

  /// Reactively updates portion weight in grams.
  void updateWeight(double newWeight) {
    if (state != null) {
      state = state!.copyWith(weightInGrams: newWeight);
    }
  }

  /// Reactively updates customized context note.
  void updateNote(String newNote) {
    if (state != null) {
      state = state!.copyWith(note: newNote);
    }
  }

  /// Resets active scanned state.
  void clear() {
    state = null;
  }
}

final activeMealProvider = StateNotifierProvider<ActiveMealNotifier, MealLog?>((ref) {
  return ActiveMealNotifier();
});
