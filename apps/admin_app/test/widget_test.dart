import 'package:flutter_test/flutter_test.dart';
import 'package:admin_app/core/admin_deps.dart';
import 'package:admin_app/main.dart';

void main() {
  testWidgets('AdminApp renders admin login screen', (tester) async {
    final deps = AdminDeps.create(baseUrl: 'http://127.0.0.1:8000');
    await tester.pumpWidget(AdminApp(deps: deps));
    expect(find.text('RideSeat Admin'), findsOneWidget);
  });
}
