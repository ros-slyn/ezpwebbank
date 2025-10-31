import 'package:flutter/material.dart';
import 'main_dashboard_screen.dart';
import 'signup_screen.dart';
import 'reset_password_screen.dart';
import '../widgets/custom_button.dart';
// NOTE: Assuming this package import is correct for your environment
import 'package:ezpwebbank/services/database_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _accountIdController = TextEditingController(
    text: 'ezpwebbank',
  ); // Pre-fill for easy testing
  final TextEditingController _passwordController = TextEditingController(
    text: 'password',
  ); // Pre-fill for easy testing
  final DatabaseService _dbService = DatabaseService();
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Use the non-instance access since init is usually only called once per service instance
    _dbService.init().catchError((e) {
      print('Database Initialization Error: $e');
    });
  }

  @override
  void dispose() {
    _accountIdController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- Authentication Logic ---
  Future<void> _login(BuildContext context) async {
    setState(() {
      _errorMessage = null; // Clear previous errors
    });

    final String accountId = _accountIdController.text.trim();
    final String password = _passwordController.text;

    if (accountId.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = 'Account ID and Password are required.';
      });
      return;
    }

    final userData = await _dbService.login(accountId, password);

    if (userData != null) {
      // Successful login
      if (!mounted) return;

      final String userAccountId = userData['accountId']!;
      final String userName = userData['name']!;

      // ✅ FIX: Using NAMED ARGUMENTS for MainDashboardScreen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => MainDashboardScreen(
            accountId: userAccountId, // Named Argument 1
            name: userName, // Named Argument 2
          ),
        ),
      );
    } else {
      // Failed login
      setState(() {
        _errorMessage = 'Invalid Account ID or Password.';
      });
    }
  }

  // --- Navigation Functions ---
  void _navigateToSignUp() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (context) => const SignUpScreen()));
  }

  void _forgotPassword() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ResetPasswordScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Wallet Login')),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // App Logo
              Icon(
                Icons.account_balance_wallet,
                size: 80,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 50),

              // Account ID Field
              TextFormField(
                controller: _accountIdController,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  labelText: 'Account ID',
                  prefixIcon: const Icon(Icons.person, color: Colors.white70),
                  errorText: _errorMessage, // Display error here
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),

              // Password Field
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock, color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 40),

              // Login Button
              CustomButton(
                text: 'Login',
                onPressed: () =>
                    _login(context), // Call the secure login function
              ),
              const SizedBox(height: 20),

              // Forgot Password & Sign Up
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Forgot Password Button
                  TextButton(
                    onPressed: _forgotPassword,
                    child: Text(
                      'Forgot Password?',
                      style: TextStyle(color: theme.colorScheme.secondary),
                    ),
                  ),

                  // Sign Up Button
                  TextButton(
                    onPressed: _navigateToSignUp,
                    child: Text(
                      'Sign Up',
                      style: TextStyle(
                        color: theme.colorScheme.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
