import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart'; // Requires Step 1 (pubspec.yaml update)
import 'package:intl/intl.dart';
import '../services/database_service.dart'; // Provides access to Transaction model

class AnalyticScreen extends StatefulWidget {
  // ✅ FIX: Added accountId field
  final String accountId;

  const AnalyticScreen({super.key, required this.accountId});

  @override
  State<AnalyticScreen> createState() => _AnalyticScreenState();
}

class _AnalyticScreenState extends State<AnalyticScreen> {
  List<Transaction> _transactions = [];
  double _totalIncome = 0.0;
  double _totalExpense = 0.0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTransactionData();
  }

  Future<void> _loadTransactionData() async {
    // ✅ FIX: Pass the widget's accountId to getTransactions
    final transactions = await DatabaseService().getTransactions(
      widget.accountId,
    );
    double income = 0.0;
    double expense = 0.0;

    // Calculate totals for the chart
    for (var tx in transactions) {
      if (tx.type == 'receive') {
        income += tx.amount;
      } else if (tx.type == 'send') {
        expense += tx.amount;
      }
    }

    if (mounted) {
      setState(() {
        _transactions = transactions; // Store the full list
        _totalIncome = income;
        _totalExpense = expense;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Analytics')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Income vs. Expense Distribution',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 1. The main Circle Analytic Graphic (Donut Chart)
                  _buildDonutChart(context),

                  const SizedBox(height: 30),

                  // 2. Summary and Legend
                  Text(
                    'Summary',
                    style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                  ),
                  const Divider(),
                  _buildSummaryRow(
                    'Total Income',
                    _totalIncome,
                    Colors.greenAccent,
                    theme,
                  ),
                  _buildSummaryRow(
                    'Total Expense',
                    _totalExpense,
                    Colors.redAccent,
                    theme,
                  ),

                  const SizedBox(height: 20),

                  // 3. Net Balance
                  _buildNetBalance(theme),

                  const SizedBox(height: 30),

                  // 4. Transaction Detail List
                  Text(
                    'Transaction History',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),

                  _buildTransactionList(theme),
                ],
              ),
            ),
    );
  }

  // --- Widget Builders ---

  Widget _buildDonutChart(BuildContext context) {
    final total = _totalIncome + _totalExpense;

    if (total == 0) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text(
          'No transaction data available for analysis.',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: Colors.white54),
        ),
      );
    }

    final incomePercentage = (_totalIncome / total) * 100;
    final expensePercentage = (_totalExpense / total) * 100;

    List<PieChartSectionData> sections = [];

    if (_totalIncome > 0) {
      sections.add(
        PieChartSectionData(
          color: Colors.greenAccent,
          value: _totalIncome,
          title: '${incomePercentage.toStringAsFixed(1)}%',
          radius: 60,
          titleStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    if (_totalExpense > 0) {
      sections.add(
        PieChartSectionData(
          color: Colors.redAccent,
          value: _totalExpense,
          title: '${expensePercentage.toStringAsFixed(1)}%',
          radius: 60,
          titleStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      );
    }

    return SizedBox(
      height: 250,
      child: PieChart(
        PieChartData(
          sections: sections,
          borderData: FlBorderData(show: false),
          sectionsSpace: 2,
          centerSpaceRadius: 40, // Creates the Donut effect
          startDegreeOffset: 270,
          pieTouchData: PieTouchData(enabled: false),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(
    String title,
    double amount,
    Color color,
    ThemeData theme,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Text(title, style: theme.textTheme.bodyLarge),
            ],
          ),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetBalance(ThemeData theme) {
    final netBalance = _totalIncome - _totalExpense;
    final balanceColor = netBalance >= 0
        ? Colors.cyanAccent
        : Colors.orangeAccent;
    final balanceText = netBalance >= 0 ? 'Profit' : 'Loss';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Net Financial Result',
          style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
        ),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(balanceText, style: theme.textTheme.bodyLarge),
              Text(
                '\$${netBalance.abs().toStringAsFixed(2)}',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: balanceColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Transaction Detail List
  Widget _buildTransactionList(ThemeData theme) {
    if (_transactions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          'No transactions recorded yet.',
          style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white54),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _transactions.map((tx) {
        final isIncome = tx.type == 'receive';
        final color = isIncome ? Colors.greenAccent : Colors.redAccent;
        final icon = isIncome ? Icons.arrow_downward : Icons.arrow_upward;
        final sign = isIncome ? '+' : '-';
        final formattedDate = DateFormat('MMM d, yyyy h:mm a').format(tx.date);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // Use note or a generic description
                      tx.note ?? (isIncome ? 'Received Funds' : 'Sent Payment'),
                      style: theme.textTheme.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      formattedDate,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$sign \$${tx.amount.toStringAsFixed(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
