import 'package:flutter/material.dart';
// 🎯 ADDED IMPORT for navigation
import 'main_dashboard_screen.dart';
import 'services/database_service.dart';
import 'widgets/custom_button.dart';
import 'login_screen.dart'; // ✅ FIX: Import LoginScreen for navigation

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _accountIdController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Initialize DB service connection
    _dbService.init().catchError((e) {
      print('Database Initialization Error: $e');
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _accountIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    final name = _nameController.text.trim();
    final accountId = _accountIdController.text.trim();
    final password = _passwordController.text;

    if (name.isEmpty || accountId.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'All fields are required.';
        _isLoading = false;
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        _errorMessage = 'Password must be at least 6 characters.';
        _isLoading = false;
      });
      return;
    }

    // ✅ FIX: Calling the renamed 'signUp' method
    final success = await _dbService.signUp(accountId, password, name);

    if (success) {
      // Successful Sign Up
      if (!mounted) return;

      // ✅ FINAL FIX: Navigate back to the LoginScreen after successful signup
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const LoginScreen()),
      );
    } else {
      // Failed Sign Up (e.g., Account ID already exists)
      setState(() {
        _errorMessage = 'Account ID already exists. Please choose another.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Removed unused theme variable initialization for cleaner code
    // final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sign Up')),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // Error message display
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 20.0),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              const SizedBox(height: 50),
              // Name Field
              TextFormField(
                controller: _nameController,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.badge, color: Colors.white70),
                  // Removed conditional errorText logic, relying on the main _errorMessage
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),

              // Account ID Field
              TextFormField(
                controller: _accountIdController,
                keyboardType: TextInputType.text,
                decoration: const InputDecoration(
                  labelText: 'Choose Account ID',
                  prefixIcon: Icon(Icons.person_add, color: Colors.white70),
                  // Removed conditional errorText logic
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),

              // Password Field
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (min 6 chars)',
                  prefixIcon: Icon(Icons.lock_open, color: Colors.white70),
                  // Removed conditional errorText logic
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 40),

              // Sign Up Button with Loading Indicator
              _isLoading
                  ? const CircularProgressIndicator()
                  : CustomButton(text: 'Create Account', onPressed: _signUp),
            ],
          ),
        ),
      ),
    );
  }
}
