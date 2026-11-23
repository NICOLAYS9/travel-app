import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../widgets/status_badge.dart';

class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.instance.listReports();
  }

  Future<void> _refresh() async {
    final result = ApiService.instance.listReports();
    setState(() => _future = result);
    await result;
  }

  Future<void> _approve(String id) async {
    try {
      await ApiService.instance.approveReport(id);
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report approved')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _decline(String id) async {
    final comment = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Decline Report'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(labelText: 'Reason'),
            maxLines: 3,
            autofocus: true,
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Decline')),
          ],
        );
      },
    );
    if (comment == null) return;
    try {
      await ApiService.instance.declineReport(id, comment);
      _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report declined')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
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
        final reports = List<Map<String, dynamic>>.from(snapshot.data ?? []);
        return RefreshIndicator(
          onRefresh: _refresh,
          child: reports.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text('No reports from your employees yet.',
                            style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final r = reports[index];
                    final status = (r['status'] ?? 'pending').toString();
                    final comment = (r['manager_comment'] ?? '').toString();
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
                                  child: Text(r['title'] ?? 'Expense Report',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                ),
                                StatusBadge(status: status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('Employee: ${r['employee_name'] ?? 'Unknown'}'),
                            const SizedBox(height: 4),
                            Text('${r['period_from'] ?? '-'} to ${r['period_to'] ?? '-'}',
                                style: Theme.of(context).textTheme.bodySmall),
                            const SizedBox(height: 6),
                            Text(
                              '\$${(r['usd_amount'] as num?)?.toStringAsFixed(2) ?? (r['total_amount'] as num?)?.toStringAsFixed(2) ?? '-'}',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            if (comment.trim().isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text('Comment: $comment', style: Theme.of(context).textTheme.bodySmall),
                            ],
                            if (status == 'pending') ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _decline(r['id']),
                                      child: const Text('Decline'),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FilledButton(
                                      onPressed: () => _approve(r['id']),
                                      child: const Text('Approve'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
