import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/active_meal_provider.dart';
import '../providers/daily_history_provider.dart';

class QuickEditModal extends ConsumerStatefulWidget {
  const QuickEditModal({super.key});

  @override
  ConsumerState<QuickEditModal> createState() => _QuickEditModalState();
}

class _QuickEditModalState extends ConsumerState<QuickEditModal> {
  late TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    // Pre-populate TextField with current state note value if existing
    final activeMeal = ref.read(activeMealProvider);
    _noteController = TextEditingController(text: activeMeal?.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeMeal = ref.watch(activeMealProvider);

    if (activeMeal == null) {
      // Automatically pop the sheet if state transitions to null from external clear actions
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        }
      });
      return const SizedBox.shrink();
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32.0),
          topRight: Radius.circular(32.0),
        ),
      ),
      padding: EdgeInsets.only(
        left: 24.0,
        right: 24.0,
        top: 12.0,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24.0,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle indicator
          Center(
            child: Container(
              width: 48,
              height: 4,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Header Zone: Label & Computed Caloric Estimate
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'AI ESTIMATE FOUND',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      activeMeal.foodLabel,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: -0.5,
                          ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Reactive, bold green calories display
              Text(
                '${activeMeal.totalCalories} kcal',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Portion Control Zone: Slider
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Portion Size',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${activeMeal.weightInGrams.round()}g',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: Colors.green,
              inactiveTrackColor: Colors.green.withOpacity(0.15),
              thumbColor: Colors.green,
              overlayColor: Colors.green.withOpacity(0.2),
              valueIndicatorColor: Colors.green,
              valueIndicatorTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            child: Slider(
              value: activeMeal.weightInGrams,
              min: 50.0,
              max: 1000.0,
              divisions: 19, // Yields exactly 50g increments
              label: '${activeMeal.weightInGrams.round()}g',
              onChanged: (double value) {
                ref.read(activeMealProvider.notifier).updateWeight(value);
              },
            ),
          ),
          const SizedBox(height: 16),

          // Contextual Input Zone: TextField
          Text(
            'Custom Meal Notes',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _noteController,
            decoration: InputDecoration(
              hintText: "Add notes (e.g., 'Cooked with olive oil')",
              labelText: "Optional Recipe Notes",
              hintStyle: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.6)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.0),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.0),
                borderSide: const BorderSide(color: Colors.green, width: 2.0),
              ),
              prefixIcon: const Icon(Icons.edit_note, color: Colors.green),
            ),
            textCapitalization: TextCapitalization.sentences,
            onChanged: (String value) {
              ref.read(activeMealProvider.notifier).updateNote(value);
            },
          ),
          const SizedBox(height: 28),

          // Commit Action: Log This Meal
          ElevatedButton(
            onPressed: () {
              final confirmedMeal = ref.read(activeMealProvider);
              if (confirmedMeal != null) {
                // Log to history
                ref.read(dailyHistoryProvider.notifier).addMeal(confirmedMeal);
                // Clear scanned workspace state
                ref.read(activeMealProvider.notifier).clear();
                // Pop the bottom sheet
                Navigator.pop(context);
                // Trigger green confirmation snackbar
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.white),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Logged ${confirmedMeal.foodLabel} (${confirmedMeal.totalCalories} kcal) successfully!',
                            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    margin: const EdgeInsets.all(16.0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              elevation: 1,
              shadowColor: Colors.green.withOpacity(0.4),
              padding: const EdgeInsets.symmetric(vertical: 16.0),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16.0),
              ),
            ),
            child: const Text(
              'Log This Meal',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
