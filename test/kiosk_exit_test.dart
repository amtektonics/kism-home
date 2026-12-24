import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kism_home/app.dart';
import 'package:kism_home/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'petdb_url': 'http://127.0.0.1:9',
      'kiosk_mode': true,
      'kiosk_pin': '1234',
    });
    FlutterSecureStorage.setMockInitialValues({
      'petdb_token': 'tok',
      'petdb_username': 'tablet',
      'petdb_password': 'device-password',
    });
  });

  test('PIN or stored account password can authorize leaving kiosk mode', () async {
    final controller = AppController();
    await controller.start();
    expect(controller.kioskMode, isTrue);

    expect(await controller.exitKioskMode('wrong'), isFalse);
    expect(controller.kioskMode, isTrue);

    expect(await controller.exitKioskMode('1234'), isTrue);
    expect(controller.kioskMode, isFalse);
    expect(controller.showAdmin, isTrue);

    await controller.setKioskMode(true);
    expect(controller.kioskMode, isTrue);
    expect(controller.showAdmin, isFalse);
    controller.dispose();
  });

  testWidgets('kiosk board shows an exit button that accepts the PIN', (tester) async {
    await tester.pumpWidget(const KismApp());
    await tester.pump();
    for (var i = 0; i < 50; i++) {
      if (find.byTooltip('Exit kiosk mode').evaluate().isNotEmpty) break;
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byTooltip('Exit kiosk mode'), findsOneWidget);
    await tester.tap(find.byTooltip('Exit kiosk mode'));
    await tester.pumpAndSettle();

    expect(find.text('Exit kiosk mode'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1234');
    await tester.tap(find.widgetWithText(FilledButton, 'Exit'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Exit kiosk mode'), findsNothing);
    expect(find.byTooltip('Settings'), findsOneWidget);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Exit kiosk mode'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsNothing);
    expect(find.byTooltip('Tasks'), findsNothing);
  });
}
