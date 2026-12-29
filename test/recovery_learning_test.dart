import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keri_mind_care/recovery_learning.dart';

void main() {
  testWidgets('recovery learning centre renders Hindi and English content', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: RecoveryLearningPage(hindi: true),
    ));
    expect(find.text('सुधार की राह'), findsOneWidget);
    expect(find.textContaining('डिप्रेशन'), findsWidgets);
    await tester.pumpWidget(const MaterialApp(
      home: RecoveryLearningPage(hindi: false),
    ));
    expect(find.text('Your path towards well-being'), findsOneWidget);
    expect(find.textContaining('Depression'), findsWidgets);
  });

  testWidgets('recovery page includes videos, practices, music and support', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: RecoveryLearningPage(hindi: true),
    ));
    expect(find.text('वीडियो देखें'), findsOneWidget);
    expect(find.text('आज ही एक छोटा अभ्यास करें'), findsOneWidget);
    expect(find.text('संगीत और शांत धुनें'), findsOneWidget);
    expect(find.textContaining('Tele-MANAS'), findsWidgets);
  });
}
