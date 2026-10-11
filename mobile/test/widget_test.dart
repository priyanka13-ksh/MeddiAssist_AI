import 'package:flutter_test/flutter_test.dart';
import 'package:medvision_ai/main.dart';

void main() {
  testWidgets('MedVision AI app loads', (WidgetTester tester) async {
    await tester.pumpWidget(const MedVisionApp());

    await tester.pumpAndSettle();

    expect(find.byType(MedVisionApp), findsOneWidget);
  });
}