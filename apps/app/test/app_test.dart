import 'package:flutter_test/flutter_test.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('the app starts under its own name', (tester) async {
    await pumpApp(tester);

    expect(find.text('Fic Hoard'), findsOneWidget);
    expect(find.text('Keep track of the fanfiction you read.'), findsOneWidget);
  });
}
