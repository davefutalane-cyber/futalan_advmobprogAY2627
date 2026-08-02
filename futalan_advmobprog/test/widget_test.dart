import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:futalan_advmobprog/main.dart';

void main() {
  testWidgets('Counter increments and theme switch toggles app state', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (context) => ThemeModel(),
        child: const MyApp(),
      ),
    );

    expect(find.text('0'), findsOneWidget);
    expect(find.text('1'), findsNothing);

    await tester.tap(find.byIcon(Icons.add));
    await tester.pump();

    expect(find.text('0'), findsNothing);
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.brightness_6));
    await tester.pumpAndSettle();

    expect(find.text('Theme Screen'), findsOneWidget);
    expect(find.byIcon(Icons.light_mode), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pump();

    expect(find.byIcon(Icons.dark_mode), findsOneWidget);
  });
}
