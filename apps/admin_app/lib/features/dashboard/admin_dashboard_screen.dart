import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/admin_deps.dart';

class AdminDashboardScreen extends StatefulWidget {
  final AdminDeps deps;
  const AdminDashboardScreen({super.key, required this.deps});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  AdminDashboardMetrics? _metrics;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final m = await widget.deps.api.getAdminDashboard();
      if (!mounted) return;
      setState(() {
        _metrics = m;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Platform Command'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  child: RsErrorBanner(message: _error!, onRetry: _load),
                )
              : ListView(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.25,
                      children: [
                        RsMetricCard(
                          label: 'Platform GMV',
                          value: RsFormatters.currency(_metrics!.totalGmv),
                          icon: Icons.account_balance,
                          accentColor: RsColors.emerald,
                        ),
                        RsMetricCard(
                          label: 'Total Bookings',
                          value: '${_metrics!.totalBookings}',
                          icon: Icons.confirmation_num,
                          accentColor: RsColors.primary,
                        ),
                        RsMetricCard(
                          label: 'Pending Operators',
                          value: '${_metrics!.pendingOperatorVerifications}',
                          icon: Icons.verified_user,
                          accentColor: RsColors.amber,
                        ),
                        RsMetricCard(
                          label: 'Pending Vehicles',
                          value: '${_metrics!.pendingVehicleVerifications}',
                          icon: Icons.directions_bus,
                          accentColor: RsColors.sky,
                        ),
                        RsMetricCard(
                          label: 'Open Disputes',
                          value: '${_metrics!.openDisputes}',
                          icon: Icons.gavel,
                          accentColor: RsColors.navy800,
                        ),
                        RsMetricCard(
                          label: 'Pending Refunds',
                          value: '${_metrics!.pendingRefunds}',
                          icon: Icons.currency_exchange,
                          accentColor: RsColors.primary,
                        ),
                      ],
                    ),
                    const SizedBox(height: RsSpacing.xl),
                    RsSecondaryButton(
                      label: 'Sign Out',
                      icon: Icons.logout,
                      onPressed: () => widget.deps.api.logout(),
                    ),
                  ],
                ),
    );
  }
}
