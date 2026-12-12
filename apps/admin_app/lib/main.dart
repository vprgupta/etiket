import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';
import 'core/admin_deps.dart';
import 'features/audit/governance_audit_screen.dart';
import 'features/auth/admin_auth_screen.dart';
import 'features/dashboard/admin_dashboard_screen.dart';
import 'features/verification/verifications_and_users_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(AdminApp(deps: AdminDeps.create()));
}

class AdminApp extends StatefulWidget {
  final AdminDeps deps;
  const AdminApp({super.key, required this.deps});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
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
      title: 'RideSeat Admin',
      debugShowCheckedModeBanner: false,
      theme: RsTheme.light(),
      home: widget.deps.sessionController.isAuthenticated
          ? AdminShell(deps: widget.deps)
          : AdminAuthScreen(
              deps: widget.deps,
              onSuccess: _rebuild,
            ),
    );
  }
}

class AdminShell extends StatefulWidget {
  final AdminDeps deps;
  const AdminShell({super.key, required this.deps});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      AdminDashboardScreen(deps: widget.deps),
      VerificationsAndUsersScreen(deps: widget.deps),
      GovernanceAuditScreen(deps: widget.deps),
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
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Platform',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            selectedIcon: Icon(Icons.verified_user),
            label: 'Verify & Users',
          ),
          NavigationDestination(
            icon: Icon(Icons.policy_outlined),
            selectedIcon: Icon(Icons.policy),
            label: 'Audit & Disputes',
          ),
        ],
      ),
    );
  }
}
