import 'package:flutter_test/flutter_test.dart';
import 'package:shizukura/main.dart';

void main() {
  testWidgets('App起動テスト', (WidgetTester tester) async {
    await tester.pumpWidget(const ShizukuraApp());
    await tester.pump();
  });
}
