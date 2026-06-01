import 'dart:convert';

class MealLog {
  final String id;
  final String foodLabel;
  final double baseCaloriesPerGram;
  final double weightInGrams;
  final String note;
  final DateTime timestamp;

  MealLog({
    required this.id,
    required this.foodLabel,
    required this.baseCaloriesPerGram,
    required this.weightInGrams,
    required this.note,
    required this.timestamp,
  });

  /// Dynamically computes total calories by scaling portion size.
  int get totalCalories => (baseCaloriesPerGram * weightInGrams).round();

  /// Reactive copyWith method for state updates.
  MealLog copyWith({
    String? id,
    String? foodLabel,
    double? baseCaloriesPerGram,
    double? weightInGrams,
    String? note,
    DateTime? timestamp,
  }) {
    return MealLog(
      id: id ?? this.id,
      foodLabel: foodLabel ?? this.foodLabel,
      baseCaloriesPerGram: baseCaloriesPerGram ?? this.baseCaloriesPerGram,
      weightInGrams: weightInGrams ?? this.weightInGrams,
      note: note ?? this.note,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  /// Converts the MealLog instance to a raw JSON map for storage.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'foodLabel': foodLabel,
      'baseCaloriesPerGram': baseCaloriesPerGram,
      'weightInGrams': weightInGrams,
      'note': note,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Generates a MealLog instance from a deserialized JSON map.
  factory MealLog.fromJson(Map<String, dynamic> json) {
    return MealLog(
      id: json['id'] as String,
      foodLabel: json['foodLabel'] as String,
      baseCaloriesPerGram: (json['baseCaloriesPerGram'] as num).toDouble(),
      weightInGrams: (json['weightInGrams'] as num).toDouble(),
      note: json['note'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}
