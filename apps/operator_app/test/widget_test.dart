import 'package:flutter_test/flutter_test.dart';
import 'package:operator_app/core/operator_deps.dart';
import 'package:operator_app/main.dart';

void main() {
  testWidgets('OperatorApp renders sign-in portal', (tester) async {
    final deps = OperatorDeps.create(baseUrl: 'http://127.0.0.1:8000');
    await tester.pumpWidget(OperatorApp(deps: deps));
    expect(find.text('RideSeat Operator'), findsOneWidget);
  });
}
