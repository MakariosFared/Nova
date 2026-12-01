import 'package:flutter_test/flutter_test.dart';
import 'package:nova_robot_launcher/main.dart';

void main() {
  testWidgets('NovaRobotApp renders without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const NovaRobotApp());
    expect(find.text('ماكروز'), findsOneWidget);
  });
}
