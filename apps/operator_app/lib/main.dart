import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'core/operator_deps.dart';
import 'features/auth/operator_auth_screen.dart';
import 'features/dashboard/operator_dashboard_screen.dart';
import 'features/fleet/fleet_and_layouts_screen.dart';
import 'features/schedules/routes_and_trips_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(OperatorApp(deps: OperatorDeps.create()));
}

class OperatorApp extends StatefulWidget {
  final OperatorDeps deps;
  const OperatorApp({super.key, required this.deps});

  @override
  State<OperatorApp> createState() => _OperatorAppState();
}

class _OperatorAppState extends State<OperatorApp> {
  @override
  void initState() {
    super.initState();
    widget.deps.sessionController.addListener(_rebuild);
    widget.deps.demoMode.addListener(_rebuild);
  }

  @override
  void dispose() {
    widget.deps.sessionController.removeListener(_rebuild);
    widget.deps.demoMode.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RideSeat Operator',
      debugShowCheckedModeBanner: false,
      theme: RsTheme.light(),
      home: widget.deps.sessionController.isAuthenticated
          ? OperatorShell(deps: widget.deps)
          : OperatorAuthScreen(
              deps: widget.deps,
              onSuccess: _rebuild,
            ),
    );
  }
}

class OperatorShell extends StatefulWidget {
  final OperatorDeps deps;
  const OperatorShell({super.key, required this.deps});

  @override
  State<OperatorShell> createState() => _OperatorShellState();
}

class _OperatorShellState extends State<OperatorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isDriver =
        widget.deps.sessionController.user?.role == UserRole.driver;
    if (isDriver) {
      return Scaffold(
        body: Column(
          children: [
            if (widget.deps.demoMode.enabled)
              SafeArea(
                bottom: false,
                child: RsDemoBanner(
                  onExitDemo: widget.deps.disableDemoMode,
                ),
              ),
            Expanded(
              child: RoutesAndTripsScreen(
                deps: widget.deps,
                driverMode: true,
              ),
            ),
          ],
        ),
      );
    }

    final pages = [
      OperatorDashboardScreen(deps: widget.deps),
      FleetAndLayoutsScreen(deps: widget.deps),
      RoutesAndTripsScreen(deps: widget.deps),
    ];

    return Scaffold(
      body: Column(
        children: [
          if (widget.deps.demoMode.enabled)
            SafeArea(
              bottom: false,
              child: RsDemoBanner(
                onExitDemo: widget.deps.disableDemoMode,
              ),
            ),
          Expanded(child: IndexedStack(index: _index, children: pages)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (idx) => setState(() => _index = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon: Icon(Icons.directions_bus),
            label: 'Fleet & Seats',
          ),
          NavigationDestination(
            icon: Icon(Icons.schedule_outlined),
            selectedIcon: Icon(Icons.schedule),
            label: 'Trips & Manifest',
          ),
        ],
      ),
    );
  }
}
