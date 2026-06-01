import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'screens/shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    const ProviderScope(
      child: StereoDietApp(),
    ),
  );
}

class StereoDietApp extends StatelessWidget {
  const StereoDietApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'StereoDiet',
      debugShowCheckedModeBanner: false,
      
      // Integrates both premium light and dark modes reactively based on user device system settings
      themeMode: ThemeMode.system,
      
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.light,
        ),
        // Premium typography configuration
        fontFamily: 'Outfit',
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Outfit',
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      
      home: const ShellScreen(),
    );
  }
}
