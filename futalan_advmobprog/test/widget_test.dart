import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:futalan_advmobprog/main.dart';

void main() {
  testWidgets('app opens product home screen', (WidgetTester tester) async {
    await tester.pumpWidget(const RoblesAdvMobProg());

    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.byIcon(Icons.shop_2), findsOneWidget);
    expect(find.byIcon(Icons.chat), findsOneWidget);
    expect(find.byIcon(Icons.person), findsOneWidget);
  });
}
