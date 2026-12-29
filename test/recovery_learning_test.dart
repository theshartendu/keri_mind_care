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
    await tester.scrollUntilVisible(find.text('वीडियो देखें'), 300);
    expect(find.text('वीडियो देखें'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('आज ही एक छोटा अभ्यास करें'), 300);
    expect(find.text('आज ही एक छोटा अभ्यास करें'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('संगीत और शांत धुनें'), 300);
    expect(find.text('संगीत और शांत धुनें'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Tele-MANAS').last, 300);
    expect(find.textContaining('Tele-MANAS'), findsWidgets);
  });
}
