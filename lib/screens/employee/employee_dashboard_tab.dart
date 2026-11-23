import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../widgets/status_badge.dart';
import 'add_expense_screen.dart';

class EmployeeDashboardTab extends StatefulWidget {
  const EmployeeDashboardTab({super.key});

  @override
  State<EmployeeDashboardTab> createState() => _EmployeeDashboardTabState();
}

class _EmployeeDashboardTabState extends State<EmployeeDashboardTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.instance.employeeDashboard();
  }

  Future<void> _refresh() async {
    final result = ApiService.instance.employeeDashboard();
    setState(() => _future = result);
    await result;
  }

  Future<void> _openAddExpense() async {
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
    if (added == true) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddExpense,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorView(message: snapshot.error.toString(), onRetry: _refresh);
          }
          final data = snapshot.data!;
          final expenses = List<Map<String, dynamic>>.from(data['expenses'] ?? []);
          final reports = List<Map<String, dynamic>>.from(data['reports'] ?? []);

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              children: [
                Text('My Expenses', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (expenses.isEmpty)
                  const _EmptyHint(text: 'No expenses yet. Tap "Add Expense" to submit your first one.')
                else
                  ...expenses.map((e) => _ExpenseCard(expense: e)),
                const SizedBox(height: 24),
                Text('My Reports', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                if (reports.isEmpty)
                  const _EmptyHint(text: 'No reports yet.')
                else
                  ...reports.map((r) => _ReportCard(report: r)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  final Map<String, dynamic> expense;
  const _ExpenseCard({required this.expense});

  @override
  Widget build(BuildContext context) {
    final status = (expense['report_status'] ?? expense['status'] ?? 'pending').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(expense['destination'] ?? '-',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 4),
            Text(expense['purpose'] ?? '-', style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 6),
            Text('${expense['date_from'] ?? '-'} to ${expense['date_to'] ?? '-'}',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              '${(expense['amount'] as num?)?.toStringAsFixed(2) ?? '-'} ${expense['currency'] ?? ''}   '
              '(\$${(expense['usd_amount'] as num?)?.toStringAsFixed(2) ?? '-'})',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final Map<String, dynamic> report;
  const _ReportCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final status = (report['status'] ?? 'pending').toString();
    final comment = (report['manager_comment'] ?? '').toString();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(report['title'] ?? 'Expense Report',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                StatusBadge(status: status),
              ],
            ),
            const SizedBox(height: 6),
            Text('${report['period_from'] ?? '-'} to ${report['period_to'] ?? '-'}',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 6),
            Text(
              '\$${(report['usd_amount'] as num?)?.toStringAsFixed(2) ?? (report['total_amount'] as num?)?.toStringAsFixed(2) ?? '-'}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            if (comment.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text('Manager: $comment', style: Theme.of(context).textTheme.bodySmall),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  final String text;
  const _EmptyHint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(text, style: TextStyle(color: Theme.of(context).colorScheme.outline)),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}
