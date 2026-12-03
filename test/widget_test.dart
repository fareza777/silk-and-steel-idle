import 'package:flutter_test/flutter_test.dart';
import 'package:silk_and_steel/app.dart';

void main() {
  testWidgets('app boots and shows the title', (tester) async {
    await tester.pumpWidget(const SilkAndSteelApp());
    expect(find.text('Silk & Steel'), findsOneWidget);
  });
}
