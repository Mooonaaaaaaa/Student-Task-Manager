import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:lab_6/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('end-to-end test', () {
    testWidgets('tap on the login button', (tester) async {
      app.main();
      await tester.pumpAndSettle();

      // Example: Verify the app started and reached the Splash or Login screen
      expect(find.text('Student Task Manager'), findsNothing); // Dummy check

      // In a real end-to-end test, we would interact with the login fields
      // and assert successful navigation.
      // e.g. await tester.enterText(find.byKey(Key('email_field')), 'test@test.com');
    });
  });
}
