import 'package:flutter/material.dart';
import 'layout/main_layout.dart';
import 'features/auth/login_page.dart';

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.dark);
final ValueNotifier<bool> authNotifier = ValueNotifier(false);
final ValueNotifier<String> projectNameNotifier = ValueNotifier("INFERNO");

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) {
        return MaterialApp(
          title: 'NeuroOps',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: _buildLightTheme(),
          darkTheme: _buildDarkTheme(),
          home: ValueListenableBuilder<bool>(
            valueListenable: authNotifier,
            builder: (context, isLoggedIn, _) {
              if (!isLoggedIn) {
                return LoginPage(onLogin: () => authNotifier.value = true);
              }
              return const MainLayout();
            },
          ),
        );
      },
    );
  }

  ThemeData _buildDarkTheme() {
    return ThemeData(
      brightness: Brightness.dark,
      primarySwatch: Colors.red,
      primaryColor: const Color(0xFFEF4444), // Fire Red
      scaffoldBackgroundColor: const Color(0xFF030000), // Obsidian
      cardColor: const Color(0xFF120000),
      canvasColor: const Color(0xFF0A0000),
      fontFamily: 'Outfit',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: Color(0xFFEF4444),
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
        ),
        titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        bodyMedium: TextStyle(color: Color(0xFFFDA4AF)), // Light Red/Pink
      ),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xFFEF4444),
        secondary: Color(0xFFB91C1C),
        surface: Color(0xFF1C0000),
      ),
      useMaterial3: true,
    );
  }

  ThemeData _buildLightTheme() {
    return ThemeData(
      brightness: Brightness.light,
      primarySwatch: Colors.blue,
      primaryColor: Colors.blueAccent,
      scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      fontFamily: 'Outfit',
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          color: Color(0xFF0F172A),
          fontWeight: FontWeight.bold,
        ),
        titleLarge: TextStyle(
          color: Color(0xFF0F172A),
          fontWeight: FontWeight.bold,
        ),
        bodyMedium: TextStyle(color: Colors.black87),
      ),
      useMaterial3: true,
    );
  }
}
