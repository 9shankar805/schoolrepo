import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:parent_app/main.dart';
import 'package:parent_app/providers/api_provider.dart';
import 'package:parent_app/screens/home_screen.dart';
import 'package:parent_app/screens/fees_screen.dart';
import 'package:parent_app/screens/report_card_screen.dart';

void main() {
  testWidgets('ParentsApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const ParentsApp());
    expect(find.byType(ParentsApp), findsOneWidget);
    // Advance time past initial render and animations
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.byType(ParentsApp), findsOneWidget);
  });

  testWidgets('HomeScreen and FeesScreen render without error', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ApiProvider(),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(HomeScreen), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ApiProvider(),
        child: const MaterialApp(home: FeesScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(FeesScreen), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ApiProvider(),
        child: const MaterialApp(home: ReportCardScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ReportCardScreen), findsOneWidget);
  });
}
