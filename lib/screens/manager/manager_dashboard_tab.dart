import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../widgets/status_badge.dart';

class ManagerDashboardTab extends StatefulWidget {
  const ManagerDashboardTab({super.key});

  @override
  State<ManagerDashboardTab> createState() => _ManagerDashboardTabState();
}

class _ManagerDashboardTabState extends State<ManagerDashboardTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.instance.managerDashboard();
  }

  Future<void> _refresh() async {
    final result = ApiService.instance.managerDashboard();
    setState(() => _future = result);
    await result;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(snapshot.error.toString(), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _refresh, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }
        final data = snapshot.data!;
        final pendingReports = data['pending_reports'] ?? 0;
        final totalExpenses = (data['total_expenses'] as num?)?.toDouble() ?? 0;
        final reports = List<Map<String, dynamic>>.from(data['reports'] ?? []);
        final employees = List<Map<String, dynamic>>.from(data['managed_employees'] ?? []);

        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(child: _StatCard(label: 'Pending Reports', value: '$pendingReports')),
                  const SizedBox(width: 12),
                  Expanded(child: _StatCard(label: 'This Month (USD)', value: '\$${totalExpenses.toStringAsFixed(2)}')),
                ],
              ),
              const SizedBox(height: 12),
              _StatCard(label: 'Employees Managed', value: '${employees.length}'),
              const SizedBox(height: 24),
              Text('Recent Reports', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              if (reports.isEmpty)
                Text('No reports from your employees yet.',
                    style: TextStyle(color: Theme.of(context).colorScheme.outline))
              else
                ...reports.map((r) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(r['title'] ?? 'Expense Report'),
                        subtitle: Text('${r['username'] ?? 'Unknown'} · ${r['period_from'] ?? '-'} to ${r['period_to'] ?? '-'}'),
                        trailing: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('\$${(r['usd_amount'] as num?)?.toStringAsFixed(2) ?? (r['total_amount'] as num?)?.toStringAsFixed(2) ?? '-'}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            StatusBadge(status: (r['status'] ?? 'pending').toString()),
                          ],
                        ),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
