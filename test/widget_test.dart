import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:travel_expense_app/main.dart';

void main() {
  testWidgets('Shows the login screen on cold start', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const TravelExpenseApp());
    // Let the async session-restore check (SharedPreferences lookup) resolve
    // without using pumpAndSettle, which never finishes while the splash
    // screen's CircularProgressIndicator is still animating.
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('TravelExpense Pro'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Login'), findsOneWidget);
  });
}
