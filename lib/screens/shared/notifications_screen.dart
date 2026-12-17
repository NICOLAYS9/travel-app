import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadAndMarkRead();
  }

  Future<List<dynamic>> _loadAndMarkRead() async {
    final result = await ApiService.instance.getNotifications();
    // Mirrors the web page: opening this screen marks everything read.
    await ApiService.instance.markNotificationsRead();
    return List<dynamic>.from(result['notifications'] ?? []);
  }

  Future<void> _refresh() async {
    final result = _loadAndMarkRead();
    setState(() => _future = result);
    await result;
  }

  Color _typeColor(String type) {
    if (type == 'report_approved') return Colors.green;
    if (type == 'report_declined') return Colors.red;
    return Colors.orange;
  }

  String _typeLabel(String type) => type
      .split('_')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: FutureBuilder<List<dynamic>>(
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

          final notifications = snapshot.data ?? [];
          return RefreshIndicator(
            onRefresh: _refresh,
            child: notifications.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text('No notifications yet.',
                              style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: notifications.length,
                    itemBuilder: (context, index) {
                      final n = Map<String, dynamic>.from(notifications[index]);
                      final type = (n['type'] ?? '').toString();
                      final wasUnread = n['read'] == false;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        color: wasUnread ? Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3) : null,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: _typeColor(type).withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      _typeLabel(type),
                                      style: TextStyle(color: _typeColor(type), fontSize: 11, fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  const Spacer(),
                                  Text(n['created_at'] ?? '', style: Theme.of(context).textTheme.bodySmall),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(n['message'] ?? ''),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
