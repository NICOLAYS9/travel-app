import 'package:flutter/material.dart';
import '../../services/api_service.dart';

class ManageEmployeesTab extends StatefulWidget {
  const ManageEmployeesTab({super.key});

  @override
  State<ManageEmployeesTab> createState() => _ManageEmployeesTabState();
}

class _ManageEmployeesTabState extends State<ManageEmployeesTab> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = ApiService.instance.listEmployees();
  }

  Future<void> _refresh() async {
    final result = ApiService.instance.listEmployees();
    setState(() => _future = result);
    await result;
  }

  Future<void> _openEmployeeDialog({Map<String, dynamic>? existing}) async {
    final usernameController = TextEditingController(text: existing?['username'] ?? '');
    final emailController = TextEditingController(text: existing?['email'] ?? '');
    final passwordController = TextEditingController();
    String role = existing?['role'] ?? 'employee';
    final formKey = GlobalKey<FormState>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(existing == null ? 'Add Employee' : 'Edit Employee'),
            content: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: usernameController,
                      decoration: const InputDecoration(labelText: 'Username'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: emailController,
                      decoration: const InputDecoration(labelText: 'Email'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordController,
                      decoration: InputDecoration(
                        labelText: existing == null ? 'Password' : 'New password (optional)',
                      ),
                      obscureText: true,
                      validator: (v) {
                        if (existing == null && (v == null || v.isEmpty)) return 'Required';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: role,
                      decoration: const InputDecoration(labelText: 'Role'),
                      items: const [
                        DropdownMenuItem(value: 'employee', child: Text('Employee')),
                        DropdownMenuItem(value: 'manager', child: Text('Manager')),
                      ],
                      onChanged: (v) => setDialogState(() => role = v ?? 'employee'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              FilledButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  try {
                    if (existing == null) {
                      await ApiService.instance.addEmployee(
                        username: usernameController.text.trim(),
                        email: emailController.text.trim(),
                        password: passwordController.text.trim(),
                        role: role,
                      );
                    } else {
                      await ApiService.instance.editEmployee(
                        employeeId: existing['id'],
                        username: usernameController.text.trim(),
                        email: emailController.text.trim(),
                        role: role,
                        password: passwordController.text.trim(),
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }
                },
                child: const Text('Save'),
              ),
            ],
          );
        });
      },
    );

    if (saved == true) _refresh();
  }

  Future<void> _confirmDelete(Map<String, dynamic> employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Employee'),
        content: Text('Remove ${employee['username']}? This also deletes their expenses and reports.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ApiService.instance.deleteEmployee(employee['id']);
      _refresh();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openEmployeeDialog(),
        icon: const Icon(Icons.person_add),
        label: const Text('Add'),
      ),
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
          final employees = List<Map<String, dynamic>>.from(snapshot.data ?? []);
          return RefreshIndicator(
            onRefresh: _refresh,
            child: employees.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(32),
                        child: Center(
                          child: Text('No employees yet. Tap "Add" to create one.',
                              style: TextStyle(color: Theme.of(context).colorScheme.outline)),
                        ),
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                    itemCount: employees.length,
                    itemBuilder: (context, index) {
                      final e = employees[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          title: Text(e['username'] ?? '-'),
                          subtitle: Text('${e['email'] ?? '-'} · ${(e['role'] ?? 'employee').toString().toUpperCase()}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _openEmployeeDialog(existing: e),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _confirmDelete(e),
                              ),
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
