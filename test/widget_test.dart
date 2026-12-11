import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:selfie_alarm/main.dart';

void main() {
  testWidgets('App shell renders', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: SelfieAlarmApp()));
    expect(find.text('Selfie Alarm'), findsOneWidget);
  });
}
