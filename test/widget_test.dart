import 'package:flutter_test/flutter_test.dart';
import 'package:keri_mind_care/main.dart';

void main() {
  testWidgets('app starts with KeRi Mind Care branding', (tester) async {
    await tester.pumpWidget(const KeRiMindCareApp());
    await tester.pump();
    expect(find.text('KeRi Mind Care'), findsOneWidget);
  });
}
