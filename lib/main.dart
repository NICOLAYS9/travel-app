import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'services/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/manager/manager_home_screen.dart';
import 'screens/employee/employee_home_screen.dart';

void main() {
  runApp(const TravelExpenseApp());
}

class TravelExpenseApp extends StatelessWidget {
  const TravelExpenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AuthProvider()..tryRestoreSession(),
      child: MaterialApp(
        title: 'TravelExpense Pro',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorSchemeSeed: const Color(0xFF2563EB),
          useMaterial3: true,
          appBarTheme: const AppBarTheme(centerTitle: false),
          inputDecorationTheme: const InputDecorationTheme(
            border: OutlineInputBorder(),
            filled: true,
          ),
        ),
        home: const RootRouter(),
      ),
    );
  }
}

/// Decides which top-level screen to show based on auth state/role.
class RootRouter extends StatelessWidget {
  const RootRouter({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isLoggedIn) {
      return const LoginScreen();
    }
    if (auth.role == 'manager') {
      return const ManagerHomeScreen();
    }
    return const EmployeeHomeScreen();
  }
}
