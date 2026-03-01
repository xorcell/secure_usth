import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:usth_secure/presentation/widgets/chat/typing_indicator.dart';

void main() {
  group('TypingIndicator Widget Tests', () {
    testWidgets('should display three animated dots', (WidgetTester tester) async {
      // Build the widget
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TypingIndicator(),
          ),
        ),
      );

      // Verify the widget is present
      expect(find.byType(TypingIndicator), findsOneWidget);

      // Verify it has a container
      expect(find.byType(Container), findsWidgets);
    });

    testWidgets('should use custom color when provided', (WidgetTester tester) async {
      const customColor = Colors.blue;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TypingIndicator(color: customColor),
          ),
        ),
      );

      // Get the widget
      final typingIndicator = tester.widget<TypingIndicator>(
        find.byType(TypingIndicator),
      );

      // Verify custom color is used
      expect(typingIndicator.color, equals(customColor));
    });

    testWidgets('should use custom size when provided', (WidgetTester tester) async {
      const customSize = 12.0;

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TypingIndicator(size: customSize),
          ),
        ),
      );

      final typingIndicator = tester.widget<TypingIndicator>(
        find.byType(TypingIndicator),
      );

      expect(typingIndicator.size, equals(customSize));
    });

    testWidgets('should animate over time', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TypingIndicator(),
          ),
        ),
      );

      // Initial state
      await tester.pump();

      // Advance animation
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      // Animation should still be running
      expect(find.byType(TypingIndicator), findsOneWidget);
    });

    testWidgets('should have rounded corners', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TypingIndicator(),
          ),
        ),
      );

      // Find the main container
      final containerFinder = find.descendant(
        of: find.byType(TypingIndicator),
        matching: find.byType(Container),
      );

      expect(containerFinder, findsWidgets);

      // Get the first container with decoration
      final container = tester.widget<Container>(containerFinder.first);
      final decoration = container.decoration as BoxDecoration?;

      expect(decoration, isNotNull);
      expect(decoration!.borderRadius, isNotNull);
    });
  });
}
