import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/api_service.dart';
import '../../services/auth_provider.dart';
import '../employee/book_flight_screen.dart';

class FlightsTab extends StatefulWidget {
  const FlightsTab({super.key});

  @override
  State<FlightsTab> createState() => _FlightsTabState();
}

class _FlightsTabState extends State<FlightsTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.instance.getFlights();
  }

  Future<void> _refresh() async {
    final result = ApiService.instance.getFlights();
    setState(() => _future = result);
    await result;
  }

  Color _statusColor(String status) {
    if (['cancelled', 'incident', 'diverted'].contains(status)) return Colors.red;
    if (status == 'scheduled') return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    final role = context.watch<AuthProvider>().role;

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
        final flights = List<Map<String, dynamic>>.from(data['flights'] ?? []);
        final bookingCounts = Map<String, dynamic>.from(data['booking_counts'] ?? {});

        return RefreshIndicator(
          onRefresh: _refresh,
          child: flights.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Center(
                        child: Text(
                          'No flights available right now.',
                          style: TextStyle(color: Theme.of(context).colorScheme.outline),
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: flights.length,
                  itemBuilder: (context, index) {
                    final f = flights[index];
                    final status = (f['status'] ?? 'scheduled').toString();
                    final info = bookingCounts[f['flight_number']];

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
                                  child: Text(
                                    '${f['flight_number'] ?? '-'} · ${f['airline_name'] ?? '-'}',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: _statusColor(status).withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    status[0].toUpperCase() + status.substring(1),
                                    style: TextStyle(color: _statusColor(status), fontSize: 11, fontWeight: FontWeight.w600),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(f['departure_iata'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      Text(f['departure_scheduled'] ?? '-',
                                          style: Theme.of(context).textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.arrow_forward, size: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(f['arrival_iata'] ?? '-', style: const TextStyle(fontWeight: FontWeight.w600)),
                                      Text(f['arrival_scheduled'] ?? '-',
                                          style: Theme.of(context).textTheme.bodySmall),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (role == 'manager')
                              _ClientBreakdown(info: info)
                            else
                              Align(
                                alignment: Alignment.centerRight,
                                child: FilledButton(
                                  onPressed: () async {
                                    final booked = await Navigator.of(context).push<bool>(
                                      MaterialPageRoute(builder: (_) => BookFlightScreen(flight: f)),
                                    );
                                    if (booked == true) _refresh();
                                  },
                                  child: const Text('Book for Client'),
                                ),
                              ),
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

class _ClientBreakdown extends StatelessWidget {
  final Map<String, dynamic>? info;
  const _ClientBreakdown({required this.info});

  @override
  Widget build(BuildContext context) {
    if (info == null) {
      return Text('0 clients', style: TextStyle(color: Theme.of(context).colorScheme.outline));
    }
    final count = info!['count'];
    final details = List<Map<String, dynamic>>.from(info!['details'] ?? []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$count client${count == 1 ? '' : 's'}',
          style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.w600),
        ),
        ...details.map((d) => Padding(
              padding: const EdgeInsets.only(left: 4, top: 2),
              child: Text('• ${d['client_name']} — booked by ${d['employee']}',
                  style: Theme.of(context).textTheme.bodySmall),
            )),
      ],
    );
  }
}
