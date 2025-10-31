// 1. CRITICAL FIX: Ensure the standard Flutter import is correct.
import 'package:flutter/material.dart';
// NEW FIX: Import for TextInputFormatter, essential for monetary input
import 'package:flutter/services.dart';
// 2. CRITICAL FIX: Use a relative path for local files like custom_button.dart.
import '../widgets/custom_button.dart';

import 'dart:async';

// 3. Keep the relative path for the DatabaseService.
import '../services/database_service.dart';

class SendScreen extends StatefulWidget {
  final String senderId; // The account ID of the logged-in user

  const SendScreen({super.key, required this.senderId});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  // State variables and Controllers
  final TextEditingController _accountIdController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  bool _isSending = false;
  bool _sendSuccess = false;
  bool _isLoadingBalance = true;
  double _currentBalance = 0.0; // Initial value set to 0.0

  @override
  void initState() {
    super.initState();
    _loadBalance(); // Load balance on initialization
  }

  @override
  void dispose() {
    _accountIdController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  // Fetch the sender's balance from the database
  Future<void> _loadBalance() async {
    try {
      // 🚀 FIX: Use .instance for Singleton access
      final balance = await DatabaseService.instance.getUserBalance(
        widget.senderId,
      );
      if (mounted) {
        setState(() {
          _currentBalance = balance ?? 0.0;
          _isLoadingBalance = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingBalance = false;
          _currentBalance = 0.0;
        });
      }
    }
  }

  void _confirmSend() async {
    final String receiverId = _accountIdController.text.trim();
    final double? amount = double.tryParse(_amountController.text.trim());
    final String note = _noteController.text.trim();

    if (receiverId.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid Account ID and Amount.'),
        ),
      );
      return;
    }

    // Check if the sender has enough funds locally
    if (amount > _currentBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Insufficient funds for this transaction.'),
        ),
      );
      return;
    }

    // Prevent sending to self
    if (receiverId == widget.senderId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot send funds to your own account.')),
      );
      return;
    }

    setState(() {
      _isSending = true;
    });

    // 🚀 FIX: Use .instance for Singleton access
    final success = await DatabaseService.instance.fundTransfer(
      senderId: widget.senderId,
      receiverId: receiverId,
      amount: amount,
      note: note.isNotEmpty ? note : null,
    );

    if (mounted) {
      setState(() {
        _isSending = false;
      });

      if (success) {
        // Refresh balance and show success state
        _loadBalance();
        setState(() {
          _sendSuccess = true;
        });

        // Clear inputs after success
        _accountIdController.clear();
        _amountController.clear();
        _noteController.clear();

        // Wait 2 seconds and navigate back to the main page
        Timer(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      } else {
        // Handle failure (e.g., receiver not found, or insufficient funds)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            // NOTE: The fundTransfer method in DatabaseService now correctly handles
            // the receiver existence check and returns false if it fails.
            content: Text('Transaction Failed. Check account ID or balance.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String currentBalanceDisplay =
        '\$${_currentBalance.toStringAsFixed(2)}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Funds'),
        backgroundColor: theme.colorScheme.primary,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Display Sender Balance and ID
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _isLoadingBalance
                  ? const Center(child: Text('Loading Balance...'))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Your Account: ${widget.senderId}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Available Balance: $currentBalanceDisplay',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 20),

            // Recipient Account ID Input
            TextField(
              controller: _accountIdController,
              decoration: InputDecoration(
                labelText: 'Recipient Account ID',
                hintText: 'e.g., Cheata',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.person),
              ),
            ),
            const SizedBox(height: 15),

            // Amount Input
            TextField(
              controller: _amountController,
              // Keyboard type for decimal numbers
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                // 🚀 FIX: Add formatter to only allow valid monetary input
                FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
              ],
              decoration: InputDecoration(
                labelText: 'Amount (\$)',
                hintText: 'e.g., 50.00',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.attach_money),
              ),
            ),
            const SizedBox(height: 15),

            // Note Input
            TextField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: 'Note (Optional)',
                hintText: 'e.g., Lunch payment',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: const Icon(Icons.notes),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 30),

            // Send Button or Status
            _isSending
                ? const Center(child: CircularProgressIndicator())
                : _sendSuccess
                ? Center(
                    child: Column(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 80),
                        const SizedBox(height: 10),
                        Text(
                          'Sent Successfully!',
                          style: theme.textTheme.headlineSmall,
                        ),
                      ],
                    ),
                  )
                : CustomButton(text: 'Confirm Send', onPressed: _confirmSend),
          ],
        ),
      ),
    );
  }
}
