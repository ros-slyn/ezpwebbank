import 'package:flutter/material.dart';
import 'login_screen.dart';
import 'services/database_service.dart'; // Import the new service

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService().init(); // Initialize Sembast database
  runApp(const WalletApp());
}

class WalletApp extends StatelessWidget {
  const WalletApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Digital Wallet App',
      debugShowCheckedModeBanner: false,
      theme: _buildDarkTheme(),
      home: const LoginScreen(), // Start with the Login Page
    );
  }

  ThemeData _buildDarkTheme() {
    // Custom colors matching the previous design
    const Color primaryColor = Color(0xFF5A4FCF);
    const Color background = Color(0xFF141A28);
    const Color surface = Color(0xFF1F2633);

    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primaryColor,
      colorScheme: const ColorScheme.dark(
        primary: primaryColor,
        secondary: Color(0xFF42A5F5),
        background: background,
        surface: surface,
        onPrimary: Colors.white,
        onBackground: Colors.white,
        onSurface: Colors.white70,
      ),
      fontFamily: 'Montserrat',
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        titleLarge: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(color: Colors.white70),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        labelStyle: const TextStyle(color: Colors.white54),
        hintStyle: const TextStyle(color: Colors.white38),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        elevation: 0,
      ),
    );
  }
}