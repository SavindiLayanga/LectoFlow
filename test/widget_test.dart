import 'package:flutter_test/flutter_test.dart';
import 'package:lectoflow/main.dart';

void main() {
  testWidgets('Dashboard screen loads successfully',
      (WidgetTester tester) async {

    await tester.pumpWidget(const LectoFlowApp());

    expect(find.text('LectoFlow'), findsOneWidget);

    expect(
      find.text('LectoFlow Dashboard'),
      findsOneWidget,
    );
  });
}