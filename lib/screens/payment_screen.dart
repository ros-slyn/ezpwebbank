import 'package:flutter/material.dart';
import '../widgets/custom_button.dart';
import 'dart:async';
import 'package:uuid/uuid.dart';
import '../services/database_service.dart';

class PaymentScreen extends StatefulWidget {
  // *** FIX 1: Accept the payerId ***
  final String payerId;
  const PaymentScreen({super.key, required this.payerId});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  // State for dynamic payment expansion
  String? _expandedPaymentName;
  final TextEditingController _amountController = TextEditingController();

  // State for new payment creation
  bool _showNewPaymentForm = false;
  final TextEditingController _newNameController = TextEditingController();
  final TextEditingController _newIdController = TextEditingController();

  List<PaymentMethod> _paymentMethods = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPaymentMethods();
  }

  Future<void> _loadPaymentMethods() async {
    final methods = await DatabaseService().getPaymentMethods();
    if (mounted) {
      setState(() {
        _paymentMethods = methods;
        _isLoading = false;
      });
    }
  }

  // Logic for handling payment selection
  void _togglePayment(String name) {
    if (_expandedPaymentName == name) {
      setState(() {
        _expandedPaymentName = null;
        _amountController.clear();
      });
    } else {
      setState(() {
        _expandedPaymentName = name;
        _amountController.clear();
      });
    }
  }

  // Logic for payment confirmation
  void _confirmPayment(PaymentMethod payment) async {
    final double? amount = double.tryParse(_amountController.text.trim());
    final String payerId = widget.payerId; // Get the user's ID

    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid amount.')),
      );
      return;
    }

    // *** FIX 2: Deduct money from the user's balance first ***
    final double deduction = -amount;

    final bool balanceUpdated = await DatabaseService().updateAccountBalance(
      accountId: payerId,
      amountChange: deduction,
    );

    if (!balanceUpdated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment failed: Insufficient funds or account error.'),
        ),
      );
      return;
    }
    // *** END OF FIX 2 ***

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Processing payment of \$$amount for ${payment.name}...'),
      ),
    );

    // Record Payment as a 'send' transaction
    await Future.delayed(const Duration(milliseconds: 500));

    final transaction = Transaction(
      id: const Uuid().v4(),
      type: 'send',
      amount: amount,
      date: DateTime.now(),
      accountId: payment.name,
      note: 'Bill Payment: ${payment.name} (ID: ${payment.id})',
    );

    // *** FIX 3: Use the modified saveTransaction which requires the userId ***
    await DatabaseService().saveTransaction(transaction, payerId);

    // Fold the current payment method and clean
    setState(() {
      _expandedPaymentName = null;
      _amountController.clear();
    });

    // Wait 2 seconds and navigate back to the main page
    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        // Pop will trigger the refresh in MainDashboardScreen
        Navigator.of(context).pop();
      }
    });
  }

  // Logic for creating a new payment method (Permanent)
  void _createNewPayment() async {
    final String name = _newNameController.text.trim();
    final String id = _newIdController.text.trim();

    if (name.isEmpty || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter both Payment Name and ID.')),
      );
      return;
    }

    final newPayment = PaymentMethod(
      name: name,
      id: id,
      icon: Icons.credit_card,
      color: Theme.of(context).colorScheme.secondary,
      isDefault: false,
    );

    await DatabaseService().savePaymentMethod(newPayment);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('New payment "$name" created permanently.')),
      );

      setState(() {
        _showNewPaymentForm = false;
        _newNameController.clear();
        _newIdController.clear();
      });

      await _loadPaymentMethods();
    }
  }

  void _cancelNewPayment() {
    setState(() {
      _showNewPaymentForm = false;
      _newNameController.clear();
      _newIdController.clear();
    });
  }

  void _deletePayment(String name) async {
    await DatabaseService().deletePaymentMethod(name);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment "$name" deleted permanently.')),
      );
      // If the deleted item was expanded, collapse it
      if (_expandedPaymentName == name) {
        _expandedPaymentName = null;
      }
      // Reload the list
      await _loadPaymentMethods();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Payments')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Payments')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Available Payments',
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
            ),
            const SizedBox(height: 15),

            // Dynamic Payment List loaded from the database
            ..._paymentMethods.map((payment) {
              final bool isExpanded = _expandedPaymentName == payment.name;

              return Column(
                children: [
                  _buildPaymentItem(context, payment, isExpanded),
                  if (isExpanded)
                    _buildPaymentInput(
                      context,
                      payment,
                    ), // Input field drops down
                  const Divider(color: Colors.white10, height: 1),
                ],
              );
            }).toList(),

            const Divider(color: Colors.white10, height: 30),

            // Create New Payment Button / Form Toggle
            if (!_showNewPaymentForm)
              CustomButton(
                text: 'Create New Payment Method',
                onPressed: () {
                  setState(() {
                    _showNewPaymentForm = true;
                    _expandedPaymentName = null;
                  });
                },
              )
            else
              _buildNewPaymentForm(context), // Show the form
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentItem(
    BuildContext context,
    PaymentMethod payment,
    bool isExpanded,
  ) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: payment.color.withOpacity(0.2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(payment.icon, color: payment.color, size: 24),
      ),
      title: Text(
        payment.name,
        style: theme.textTheme.titleLarge?.copyWith(fontSize: 16),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // DELETE BUTTON: Visible for ALL payment methods (Default and Custom)
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () => _deletePayment(payment.name),
            tooltip: 'Delete Payment',
          ),
          Icon(
            isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            size: 24,
            color: Colors.white54,
          ),
        ],
      ),
      onTap: () => _togglePayment(payment.name),
    );
  }

  Widget _buildPaymentInput(BuildContext context, PaymentMethod payment) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 15, top: 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Amount to Pay (\$)',
              prefixIcon: Icon(Icons.attach_money),
            ),
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 15),
          CustomButton(
            text: 'Confirm Payment',
            onPressed: () => _confirmPayment(payment),
          ),
        ],
      ),
    );
  }

  Widget _buildNewPaymentForm(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        TextFormField(
          controller: _newNameController,
          decoration: const InputDecoration(
            labelText: 'Payment Name (e.g., Internet Provider)',
            prefixIcon: Icon(Icons.title),
          ),
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 15),
        TextFormField(
          controller: _newIdController,
          decoration: const InputDecoration(
            labelText: 'Payment ID / Account Number',
            prefixIcon: Icon(Icons.numbers),
          ),
          style: const TextStyle(color: Colors.white),
        ),
        const SizedBox(height: 25),

        // Create Button
        CustomButton(text: 'Create Payment', onPressed: _createNewPayment),
        const SizedBox(height: 10),

        // Cancel Button
        TextButton(
          onPressed: _cancelNewPayment,
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.white54, fontSize: 16),
          ),
        ),
      ],
    );
  }
}
