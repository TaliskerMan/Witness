// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:witness_app/main.dart';
import 'package:witness_app/controllers/settings_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Witness smoke test', (WidgetTester tester) async {
    // Set desktop screen size to prevent layout overflow in tests
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final prefs = await SharedPreferences.getInstance();
    final settingsController = SettingsController(prefs);
    await settingsController.updateFontSize(10.0);

    await tester.pumpWidget(WitnessApp(settingsController: settingsController));

    // Verify that the dashboard view title is displayed.
    expect(find.text('Witness Dashboard'), findsOneWidget);
  });
}
