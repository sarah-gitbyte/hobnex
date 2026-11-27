import 'package:flutter_test/flutter_test.dart';
import 'package:hobnex/main.dart';

void main() {
  testWidgets('HobNexRootApp builds cleanly', (WidgetTester tester) async {
    await tester.pumpWidget(const HobnexRootApp());
    expect(find.byType(HobnexRootApp), findsOneWidget);
  });
}
