import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';
import '../widgets/custom_button.dart';
import '../services/database_service.dart';

class ReceiveScreen extends StatefulWidget {
  // *** FIX 1: Add accountId to identify the current user ***
  final String accountId;
  const ReceiveScreen({super.key, required this.accountId});

  @override
  State<ReceiveScreen> createState() => _ReceiveScreenState();
}

class _ReceiveScreenState extends State<ReceiveScreen> {
  // Use the actual accountId for the QR code data
  late final String qrCodeData;

  // State for Creator Mode
  bool _isCreatorModeActive = false;
  final TextEditingController _creatorAmountController =
      TextEditingController();
  bool _isProcessingReceive = false;

  @override
  void initState() {
    super.initState();
    // Initialize QR code data with the user's actual ID
    qrCodeData = widget.accountId;
  }

  void _shareQrCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: qrCodeData)).then((_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Wallet ID copied to clipboard'),
          duration: Duration(seconds: 1),
        ),
      );
    });
  }

  void _toggleCreatorMode() {
    setState(() {
      _isCreatorModeActive = !_isCreatorModeActive;
      if (!_isCreatorModeActive) {
        _creatorAmountController.clear();
      }
    });
  }

  // Creator Mode: Simulate a Receive Transaction
  void _acceptTransaction() async {
    final double? amount = double.tryParse(
      _creatorAmountController.text.trim(),
    );
    final String userId = widget.accountId; // Current user receiving the funds

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Creator Mode: Enter a valid amount to receive.'),
        ),
      );
      return;
    }

    setState(() {
      _isProcessingReceive = true;
    });

    await Future.delayed(const Duration(milliseconds: 500));

    // *** FIX 2: Update the user's balance first (adding a positive amount) ***
    final bool balanceUpdated = await DatabaseService().updateAccountBalance(
      accountId: userId,
      amountChange: amount, // Positive amount to add to balance
    );

    if (!balanceUpdated) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error: Failed to update balance.')),
        );
        setState(() {
          _isProcessingReceive = false;
        });
      }
      return;
    }

    // --- Transaction Recording ---
    final transaction = Transaction(
      id: const Uuid().v4(),
      type: 'receive',
      amount: amount,
      date: DateTime.now(),
      accountId: 'Creator-Test-ID', // Sender ID for the test
      note: 'Creator Mode Test Receive',
    );

    // *** FIX 3: Save the transaction and associate it with the current user's ID ***
    await DatabaseService().saveTransaction(transaction, userId);
    // --- End Transaction Recording ---

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'SUCCESS! Received \$${amount.toStringAsFixed(2)} (Test).',
          ),
          duration: const Duration(seconds: 2),
        ),
      );

      // Clean up and hide input after successful "receive"
      setState(() {
        _isProcessingReceive = false;
        _isCreatorModeActive = false;
        _creatorAmountController.clear();
      });

      // Go back to the dashboard (triggers balance reload)
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Receive Funds'),
        actions: [
          // Creator Mode Button
          TextButton(
            onPressed: _toggleCreatorMode,
            child: Text(
              _isCreatorModeActive ? 'Exit Creator' : 'Creator Mode',
              style: TextStyle(
                color: _isCreatorModeActive
                    ? Colors.redAccent
                    : theme.colorScheme.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            // QR Code Section
            Text('Scan to Receive Payment', style: theme.textTheme.titleLarge),
            const SizedBox(height: 30),

            Container(
              width: 250,
              height: 250,
              color: Colors.white,
              alignment: Alignment.center,
              child: Text(
                'QR Code for:\n$qrCodeData',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: theme.colorScheme.background,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 50),

            // Share QR Code Button
            CustomButton(
              text: 'Share Wallet ID',
              onPressed: () => _shareQrCode(context),
            ),
            const SizedBox(height: 50),

            // --- Creator Mode Interface ---
            if (_isCreatorModeActive) _buildCreatorModeInput(context),
          ],
        ),
      ),
    );
  }

  Widget _buildCreatorModeInput(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Developer Test: Mock Receive',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 15),

          TextFormField(
            controller: _creatorAmountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount to Receive (Test)',
              prefixIcon: Icon(Icons.attach_money),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 20),

          // Action Buttons
          Row(
            children: [
              // Accept/Send Button
              Expanded(
                child: CustomButton(
                  text: _isProcessingReceive
                      ? 'Processing...'
                      : 'Accept Transaction',
                  onPressed: _isProcessingReceive ? () {} : _acceptTransaction,
                ),
              ),
              const SizedBox(width: 10),

              // Cancel Button
              Expanded(
                child: OutlinedButton(
                  onPressed: _isProcessingReceive ? null : _toggleCreatorMode,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white54,
                    side: const BorderSide(color: Colors.white24),
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
