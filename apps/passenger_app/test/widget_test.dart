import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/core/app_dependencies.dart';
import 'package:passenger_app/main.dart';

void main() {
  Future<void> verifyViewport(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final deps = AppDependencies.create(baseUrl: 'http://127.0.0.1:8000');
    await tester.pumpWidget(PassengerApp(deps: deps));
    await tester.pump();

    expect(find.text('Your next journey, in full view.'), findsOneWidget);
    expect(find.text('Explore journeys'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add).first);
    await tester.pump();
    expect(find.text('2 Pax'), findsOneWidget);

    await tester.tap(find.text('Try Demo'));
    await tester.pumpAndSettle();

    expect(find.text('DEMO MODE • Simulated Local Data (Not Live)'),
        findsOneWidget);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -320));
    await tester.pumpAndSettle();

    expect(find.text('Alpine Executive Coaches'), findsOneWidget);
    expect(find.text('NPR 1,600'), findsOneWidget);
    expect(find.text('Sample Preview'), findsOneWidget);
    expect(find.text('Select Seats'), findsWidgets);

    await tester.tap(find.text('My Trips'));
    await tester.pumpAndSettle();
    expect(find.text('RS-DEMO-8421'), findsOneWidget);

    await tester.tap(find.text('Support'));
    await tester.pumpAndSettle();
    expect(find.text('Help & Support'), findsOneWidget);
    expect(find.text('Quick Help Topics'), findsOneWidget);
    expect(find.text('Frequently Asked Questions'), findsOneWidget);

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Passenger Details'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Language & Region'), findsOneWidget);
    expect(find.text('Notification Preferences'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Payments & Refunds (NPR)'), findsOneWidget);
  }

  testWidgets('PassengerApp renders cleanly at 360x640 without overflow',
      (tester) async {
    await verifyViewport(tester, const Size(360, 640));
  });

  testWidgets('PassengerApp renders cleanly at 412x915 without overflow',
      (tester) async {
    await verifyViewport(tester, const Size(412, 915));
  });

  testWidgets('My Trips signed-out empty state navigates to Explore',
      (tester) async {
    final deps = AppDependencies.create(baseUrl: 'http://127.0.0.1:8000');
    await tester.pumpWidget(PassengerApp(deps: deps));

    await tester.tap(find.text('My Trips'));
    await tester.pumpAndSettle();

    expect(find.text('Sign in to access your tickets'), findsOneWidget);
    expect(find.text('Browse Nepal Routes'), findsOneWidget);

    await tester.tap(find.text('Browse Nepal Routes'));
    await tester.pumpAndSettle();
    expect(find.text('Explore journeys'), findsOneWidget);
  });

  testWidgets('EtiketSplashScreen displays branding and transitions to Home',
      (tester) async {
    final deps = AppDependencies.create(baseUrl: 'http://127.0.0.1:8000');
    await tester.pumpWidget(PassengerApp(deps: deps, showSplash: true));
    await tester.pump();

    expect(find.text('TRAVEL ALL NEPAL'), findsOneWidget);
    expect(find.text('Every highway. Every seat.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10, milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Your next journey, in full view.'), findsOneWidget);
  });
}
