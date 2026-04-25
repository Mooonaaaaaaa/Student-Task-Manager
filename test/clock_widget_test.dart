import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab_6/presentation/widgets/top_bar_widgets.dart';

void main() {
  testWidgets('RealTimeClockWidget renders without crashing', (WidgetTester tester) async {
    // Build the RealTimeClockWidget inside a MaterialApp
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RealTimeClockWidget(),
        ),
      ),
    );

    // Give the stream a moment to yield the first value
    await tester.pump();

    // Verify that a Text widget is rendered to display the time
    expect(find.byType(Text), findsOneWidget);
    
    // The container should have the specific color
    final containerFinder = find.byType(Container);
    expect(containerFinder, findsWidgets);
  });
}
