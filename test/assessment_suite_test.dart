import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keri_mind_care/assessment_suite.dart';

void main() {
  test('assessment forms expose the expected number of items', () {
    expect(dass21.questions, hasLength(21));
    expect(gds15.questions, hasLength(15));
    expect(gds30.questions, hasLength(30));
    expect(phqA.questions, hasLength(9));
    expect(psc17.questions, hasLength(17));
    expect(psc35.questions, hasLength(35));
  });

  test('DASS-21 keeps three separate doubled subscale scores', () {
    final zero = dass21.score(List<int>.filled(21, 0), 25);
    expect(zero['details']['Depression']['score'], 0);
    expect(zero['details']['Anxiety']['score'], 0);
    expect(zero['details']['Stress']['score'], 0);

    final max = dass21.score(List<int>.filled(21, 3), 25);
    expect(max['details']['Depression']['score'], 42);
    expect(max['details']['Anxiety']['score'], 42);
    expect(max['details']['Stress']['score'], 42);
  });

  test('GDS short and long forms use their own reverse-keyed yes/no scoring', () {
    const shortYesItems = {2, 3, 4, 6, 8, 9, 10, 12, 14, 15};
    final shortAnswers = List<int>.generate(15, (i) => shortYesItems.contains(i + 1) ? 0 : 1);
    expect(gds15.score(shortAnswers, 70)['score'], 15);

    const longYesItems = {2, 3, 4, 6, 8, 10, 11, 12, 13, 14, 16, 17, 18, 20, 22, 23, 24, 25, 26, 28};
    final longAnswers = List<int>.generate(30, (i) => longYesItems.contains(i + 1) ? 0 : 1);
    expect(gds30.score(longAnswers, 70)['score'], 30);
  });

  test('PHQ-A item 9 triggers a separate safety flag', () {
    final answers = List<int>.filled(9, 0)..[8] = 1;
    final result = phqA.score(answers, 15);
    expect(result['score'], 1);
    expect(result['safetyFlag'], isTrue);
  });

  test('PSC-17 calculates total and subscale scores', () {
    final answers = List<int>.filled(17, 0);
    for (final i in [0, 2, 6, 12]) {
      answers[i] = 2;
    }
    final result = psc17.score(answers, 9);
    expect(result['score'], 8);
    expect(result['details']['Attention']['score'], 8);
    expect(result['band'], 'Follow-up evaluation suggested');
  });

  test('PSC-35 excludes school-specific items for ages four and five', () {
    final result = psc35.score(List<int>.filled(35, 2), 4);
    expect(result['score'], 62);
    expect(result['maxScore'], 62);
    expect(result['band'], 'Follow-up evaluation suggested');
  });

  test('age boundaries are explicit and conservative', () {
    expect(psc35.minAge, 4);
    expect(psc35.maxAge, 16);
    expect(phqA.minAge, 11);
    expect(phqA.maxAge, 17);
    expect(dass21.minAge, 18);
    expect(gds15.minAge, 60);
    expect(gds30.minAge, 60);
    expect(gad2.minAge, 18);
    expect(gad7.minAge, 18);
    expect(cesd.minAge, 16);
    expect(scaredChild.minAge, 8);
    expect(scaredChild.maxAge, 18);
    expect(scaredParent.minAge, 8);
    expect(scaredParent.maxAge, 18);
    expect(psc17.minAge, 4);
    expect(psc17.maxAge, 17);
    expect(psc35.maxAge, 16);
    expect(phqA.minAge, 11);
    expect(phqA.maxAge, 17);
    expect(cesd.minAge, 16);
    expect(cesd.maxAge, 120);
    expect(scaredChild.minAge, 8);
    expect(scaredChild.maxAge, 18);
    expect(scaredParent.minAge, 8);
    expect(scaredParent.maxAge, 18);
  });

  testWidgets('PPSC/SWYC and BDI-II are removed from the pediatric catalog', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: AssessmentSuitePage(
        age: 12,
        hindi: true,
        onStartPhq9: (_) {},
        onStartPhq2: (_) {},
        onCompleted: (result) async {},
      ),
    ));
    expect(find.text('PPSC / SWYC'), findsNothing);
    expect(find.text('BDI-II'), findsNothing);
    await tester.scrollUntilVisible(find.text('PSC-35'), 350);
    expect(find.text('PSC-35'), findsOneWidget);
  });

  test('PHQ-2 contains two questions and uses the standard initial-screen threshold', () {
    expect(phq2.questions, hasLength(2));
    expect(phq2.minAge, 18);
    expect(phq2.maxAge, 120);
    expect(phq2.score([0, 0], 30)['score'], 0);
    expect(phq2.score([1, 1], 30)['score'], 2);
    expect(phq2.score([1, 2], 30)['score'], 3);
    expect(phq2.score([1, 2], 30)['band'], contains('Positive'));
  });

  testWidgets('PHQ-2 card launches its dedicated PHQ-9-style flow callback for adults', (tester) async {
    int? launchedAge;
    await tester.pumpWidget(MaterialApp(
      home: AssessmentSuitePage(
        age: 30,
        hindi: false,
        onStartPhq9: (_) {},
        onStartPhq2: (age) => launchedAge = age,
        onCompleted: (result) async {},
      ),
    ));
    final card = find.byKey(const ValueKey('assessment-card-PHQ-2'));
    await tester.scrollUntilVisible(card, 320);
    await tester.pumpAndSettle();
    expect(tester.widget<ListTile>(card).onTap, isNotNull);
    tester.widget<ListTile>(card).onTap!.call();
    expect(launchedAge, 30);
  });

  test('brief screeners return the expected maximum scores and thresholds', () {
    expect(phq2.questions, hasLength(2));
    expect(phq2.score([0, 0], 30)['score'], 0);
    expect(phq2.score([1, 1], 30)['score'], 2);
    expect(phq2.score([1, 2], 30)['score'], 3);
    expect(phq2.score([1, 2], 30)['maxScore'], 6);
    expect(phq2.score([1, 2], 30)['band'], 'Positive initial screen');
    expect(gad2.questions, hasLength(2));
    expect(gad7.questions, hasLength(7));
    expect(gad2.score([1, 2], 30)['maxScore'], 6);
    expect(gad7.score(List<int>.filled(7, 3), 30)['score'], 21);
    expect(gad7.score(List<int>.filled(7, 3), 30)['band'], 'Severe anxiety symptoms');
  });

  test('CES-D reverse-keyed positive items are scored in the opposite direction', () {
    final allZero = cesd.score(List<int>.filled(20, 0), 25);
    expect(allZero['score'], 12);
    expect(allZero['maxScore'], 60);
    final allThree = cesd.score(List<int>.filled(20, 3), 25);
    expect(allThree['score'], 48);
  });

}
