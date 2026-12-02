import 'package:fic_hoard/app.dart';
import 'package:flutter_test/flutter_test.dart';

/// Starts the whole app at [location], as a reader's device would.
Future<void> pumpApp(WidgetTester tester, {String location = '/'}) async {
  await tester.pumpWidget(
    FicHoardApp(router: buildRouter(initialLocation: location)),
  );
  // One more frame: the translations arrive after the first.
  await tester.pump();
}
