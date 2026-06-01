import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/active_meal_provider.dart';
import '../models/meal_log.dart';
import '../widgets/quick_edit_modal.dart';
import 'dashboard_history_screen.dart';
import 'camera_scanning_screen.dart';

class ShellScreen extends ConsumerStatefulWidget {
  const ShellScreen({super.key});

  @override
  ConsumerState<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends ConsumerState<ShellScreen> {
  int _currentIndex = 0;
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Global listener watching activeMealProvider state.
    // If a food scan responds and populates the active state,
    // we automatically trigger the Quick Edit bottom sheet modal.
    ref.listen<MealLog?>(activeMealProvider, (previous, next) {
      if (next != null) {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          barrierColor: Colors.black.withOpacity(0.55),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(32.0),
              topRight: Radius.circular(32.0),
            ),
          ),
          builder: (context) => const QuickEditModal(),
        ).then((_) {
          // If the bottom sheet gets popped manually (e.g. tapping outside, swipe down),
          // ensure we reset the active state to null to allow subsequent scans.
          if (ref.read(activeMealProvider) != null) {
            ref.read(activeMealProvider.notifier).clear();
          }
        });
      }
    });

    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        children: [
          DashboardHistoryScreen(
            onNavigateToCamera: () => _onTabSelected(1),
          ),
          const CameraScanningScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _onTabSelected,
          elevation: 8,
          indicatorColor: Colors.green.withOpacity(0.18),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard, color: Colors.green),
              label: 'History Diary',
            ),
            NavigationDestination(
              icon: Icon(Icons.camera_alt_outlined),
              selectedIcon: Icon(Icons.camera_alt, color: Colors.green),
              label: 'Scan Plate',
            ),
          ],
        ),
      ),
    );
  }
}
