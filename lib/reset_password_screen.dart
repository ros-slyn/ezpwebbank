import 'package:flutter/material.dart';
import 'services/database_service.dart';
import 'widgets/custom_button.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _accountIdController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final DatabaseService _dbService = DatabaseService();
  String? _errorMessage;

  Future<void> _resetPassword() async {
    setState(() {
      _errorMessage = null;
    });

    final accountId = _accountIdController.text.trim();
    final newPassword = _newPasswordController.text;

    if (accountId.isEmpty || newPassword.isEmpty) {
      setState(() {
        _errorMessage = 'Account ID and New Password are required.';
      });
      return;
    }

    if (newPassword.length < 6) {
      setState(() {
        _errorMessage = 'New password must be at least 6 characters.';
      });
      return;
    }

    final success = await _dbService.resetPassword(accountId, newPassword);

    if (success) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password successfully reset!')),
      );
      // Go back to the Login Screen
      Navigator.of(context).pop();
    } else {
      setState(() {
        _errorMessage = 'Account ID not found.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Reset Password')),
      body: Padding(
        padding: const EdgeInsets.all(30.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              const SizedBox(height: 50),
              Text(
                'Enter your Account ID and a new password.',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              // Account ID Field
              TextFormField(
                controller: _accountIdController,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  labelText: 'Account ID',
                  prefixIcon: const Icon(Icons.person, color: Colors.white70),
                  errorText: _errorMessage,
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 20),

              // New Password Field
              TextFormField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  prefixIcon: Icon(Icons.lock_reset, color: Colors.white70),
                ),
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 40),

              // Reset Button
              CustomButton(text: 'Reset Password', onPressed: _resetPassword),
            ],
          ),
        ),
      ),
    );
  }
}
