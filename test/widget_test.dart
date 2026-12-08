import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:walkloop/app/app.dart';

void main() {
  testWidgets('WalkLoopApp renders planner screen smoke test', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: WalkLoopApp(),
      ),
    );

    expect(find.text('WalkLoop'), findsOneWidget);
  });
}
