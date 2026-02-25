import 'package:flutter_test/flutter_test.dart';
import 'package:glow_cycle/main.dart';

void main() {
  testWidgets('App starts successfully', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const GlowCycleApp());

    // Verify the app name appears on the splash screen.
    expect(find.text('GlowCycle'), findsOneWidget);
  });
}
