import 'package:flutter_test/flutter_test.dart';
import 'package:tunetag/main.dart';

void main() {
  testWidgets('TuneTag smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MP3TaggerApp());
    expect(find.text('TuneTag'), findsOneWidget);
  });
}
