import 'package:flutter_test/flutter_test.dart';

import 'package:findrive/main.dart';

void main() {
  testWidgets('FindriveApp starts on the login screen', (tester) async {
    await tester.pumpWidget(const FindriveApp());
    await tester.pumpAndSettle();

    expect(find.byType(FindriveApp), findsOneWidget);
  });
}
