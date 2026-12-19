import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sportcar/main.dart';

void main() {
  testWidgets('App abre na tela de produtos', (WidgetTester tester) async {
    await tester.pumpWidget(const Sportcar());
    await tester.pump();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Pesquisar carros...'), findsOneWidget);
  });
}
