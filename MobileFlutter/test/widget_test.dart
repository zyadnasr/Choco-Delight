import 'package:choco_delight_mobile/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the splash and reaches first-run onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ChocoDelightApp());

    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pump();

    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
