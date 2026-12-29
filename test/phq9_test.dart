import 'package:flutter_test/flutter_test.dart';
import 'package:keri_mind_care/main.dart';

void main() {
  test('PHQ-2 contains exactly two items', () {
    expect(phq2Questions, hasLength(2));
    expect(phq2Band(2, false), 'Below initial screening threshold');
    expect(phq2Band(3, false), 'Further assessment suggested');
  });
  test('PHQ-9 contains nine items', () {
    expect(questions, hasLength(9));
  });
  test('score bands map to expected ranges', () {
    expect(band(0, false), 'Minimal symptom range');
    expect(band(5, false), 'Mild symptom range');
    expect(band(10, false), 'Moderate symptom range');
    expect(band(15, false), 'Moderately severe symptom range');
    expect(band(20, false), 'Severe symptom range');
  });
}
