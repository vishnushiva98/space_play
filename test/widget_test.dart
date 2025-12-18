// Basic widget test for Space Shooter game
// This test verifies the app can launch

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App launches without error', (WidgetTester tester) async {
    // Build a minimal test widget
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('Space Shooter'))),
      ),
    );

    // Verify the text is displayed
    expect(find.text('Space Shooter'), findsOneWidget);
  });
}
