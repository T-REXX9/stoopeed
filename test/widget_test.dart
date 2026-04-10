import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:stoopeed/app.dart';

void main() {
  testWidgets('renders StooPeed welcome experience', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: StoopeedApp()));
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.text('STOOPEED'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });
}
