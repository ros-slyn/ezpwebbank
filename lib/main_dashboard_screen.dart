import 'package:flutter/material.dart';
import 'dart:async';

// FIX: Changed all package imports to relative imports
import 'widgets/action_button.dart';
import 'login_screen.dart';
import 'screens/receive_screen.dart';
import 'screens/send_screen.dart';
import 'screens/payment_screen.dart';
import 'screens/analytic_screen.dart';
import 'services/database_service.dart';

// NOTE: Assuming the Transaction class is defined in database_service.dart

enum DashboardAction { receive, send, payment, analytic }

class MainDashboardScreen extends StatefulWidget {
  // ✅ CRITICAL FIX CONFIRMED: Requires named arguments only
  final String accountId;
  final String name;

  const MainDashboardScreen({
    super.key,
    required this.accountId,
    required this.name,
  });

  @override
  State<MainDashboardScreen> createState() => _MainDashboardScreenState();
}

class _MainDashboardScreenState extends State<MainDashboardScreen> {
  double _currentBalance = 0.0;
  bool _isLoading = true;
  List<Transaction> _recentTransactions = [];

  @override
  void initState() {
    super.initState();
    _loadBalance();
  }

  Future<void> _loadBalance() async {
    // Only set loading state if not already loading
    if (!_isLoading) {
      if (mounted) setState(() => _isLoading = true);
    }

    final accountId = widget.accountId;

    try {
      // NOTE: Using the default constructor access for DatabaseService
      final balance = await DatabaseService().getUserBalance(accountId);
      await _loadRecentActivity();

      if (mounted) {
        setState(() {
          _currentBalance = balance ?? 0.0;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading balance for ${widget.accountId}: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _currentBalance = 0.0;
        });
      }
    }
  }

  Future<void> _loadRecentActivity() async {
    try {
      final transactions = await DatabaseService().getTransactions(
        widget.accountId,
      );

      // Filtering and taking the top 5 transactions
      final userTransactions = transactions
          .where((tx) {
            // Assuming getTransactions handles the primary filtering by user
            return true;
          })
          .take(5)
          .toList();

      if (mounted) {
        setState(() {
          _recentTransactions = userTransactions;
        });
      }
    } catch (e) {
      print('Error loading transactions: $e');
    }
  }

  void _signOut(BuildContext context) {
    // Navigating back to LoginScreen
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  /// **FIX: Ensures accountId is passed to all relevant screens.**
  Future<void> _handleDashboardAction(DashboardAction action) async {
    Widget screen;

    switch (action) {
      case DashboardAction.receive:
        // *** FIX APPLIED: Pass the current user's ID to ReceiveScreen ***
        screen = ReceiveScreen(accountId: widget.accountId);
        break;
      case DashboardAction.send:
        // Correctly passing named argument 'senderId'
        screen = SendScreen(senderId: widget.accountId);
        break;
      case DashboardAction.payment:
        // Passing the current user's ID as 'payerId'
        screen = PaymentScreen(payerId: widget.accountId);
        break;
      case DashboardAction.analytic:
        // Pass accountId to AnalyticScreen
        screen = AnalyticScreen(accountId: widget.accountId);
        break;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => screen),
    );
    // Refresh data after returning from a screen
    await _loadBalance();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final Color primaryColor = theme.colorScheme.primary;

    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Dashboard')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final String currentBalanceDisplay =
        '\$${_currentBalance.toStringAsFixed(2)}';
    const String version = 'BETA v0.2.1';

    return Scaffold(
      appBar: AppBar(
        // Display the user's friendly name
        title: Text(
          widget.name,
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () => _signOut(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadBalance,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              // --- Current Balance Card ---
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Total Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 16),
                    ),
                    const SizedBox(height: 5),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          currentBalanceDisplay,
                          style: theme.textTheme.displayLarge?.copyWith(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            version,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // --- 4 Main Buttons ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ActionButton(
                    icon: Icons.qr_code,
                    label: 'Receive',
                    onPressed: () =>
                        _handleDashboardAction(DashboardAction.receive),
                  ),
                  ActionButton(
                    icon: Icons.send,
                    label: 'Send',
                    onPressed: () =>
                        _handleDashboardAction(DashboardAction.send),
                  ),
                  ActionButton(
                    icon: Icons.payment,
                    label: 'Payment',
                    onPressed: () =>
                        _handleDashboardAction(DashboardAction.payment),
                  ),
                  ActionButton(
                    icon: Icons.bar_chart,
                    label: 'Analytic',
                    onPressed: () =>
                        _handleDashboardAction(DashboardAction.analytic),
                  ),
                ],
              ),
              const SizedBox(height: 30),

              // --- Recent Activity ---
              Text(
                'Recent Activity',
                style: theme.textTheme.titleLarge?.copyWith(fontSize: 20),
              ),
              const SizedBox(height: 10),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _recentTransactions.length,
                itemBuilder: (context, index) {
                  final tx = _recentTransactions[index];
                  final isSend = tx.type == 'send';
                  final icon = isSend
                      ? Icons.arrow_upward
                      : Icons.arrow_downward;
                  final color = isSend ? Colors.redAccent : Colors.greenAccent;
                  final prefix = isSend ? '-' : '+';

                  return Card(
                    color: theme.colorScheme.surface.withOpacity(0.1),
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ListTile(
                      leading: Icon(icon, color: color),
                      title: Text(
                        // Display description based on transaction type
                        isSend ? 'Sent payment' : 'Received funds',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      subtitle: Text(
                        tx.note ?? 'No note',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      trailing: Text(
                        '$prefix\$${tx.amount.toStringAsFixed(2)}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
