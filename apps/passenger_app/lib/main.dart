import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/app_dependencies.dart';
import 'design_system/passenger_design_system.dart';
import 'features/home/home_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/splash/splash_screen.dart';
import 'features/support/support_screen.dart';
import 'features/tickets/my_trips_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(PassengerApp(deps: AppDependencies.create(), showSplash: true));
}

class PassengerApp extends StatelessWidget {
  final AppDependencies deps;
  final bool showSplash;

  const PassengerApp({
    super.key,
    required this.deps,
    this.showSplash = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
      child: MaterialApp(
        title: 'ETIKET',
        debugShowCheckedModeBanner: false,
        theme: RsTheme.light(),
        home: showSplash
            ? EtiketSplashScreen(nextScreen: PassengerShell(deps: deps))
            : PassengerShell(deps: deps),
      ),
    );
  }
}

class PassengerShell extends StatefulWidget {
  final AppDependencies deps;

  const PassengerShell({super.key, required this.deps});

  @override
  State<PassengerShell> createState() => _PassengerShellState();
}

class _PassengerShellState extends State<PassengerShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    widget.deps.demoMode.addListener(_onModeChanged);
  }

  @override
  void dispose() {
    widget.deps.demoMode.removeListener(_onModeChanged);
    super.dispose();
  }

  void _onModeChanged() {
    if (mounted) setState(() {});
  }

  void _switchToExplore() => setState(() => _index = 0);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeScreen(deps: widget.deps),
      MyTripsScreen(
        deps: widget.deps,
        onExploreTrips: _switchToExplore,
      ),
      SupportScreen(
        deps: widget.deps,
        onExploreTrips: _switchToExplore,
      ),
      ProfileScreen(deps: widget.deps),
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
          Expanded(
            child: IndexedStack(index: _index, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (idx) => setState(() => _index = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore),
            label: 'Explore',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_num_outlined),
            selectedIcon: Icon(Icons.confirmation_num),
            label: 'My Trips',
          ),
          NavigationDestination(
            icon: Icon(Icons.support_agent_outlined),
            selectedIcon: Icon(Icons.support_agent),
            label: 'Support',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
