import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/operator_deps.dart';

class OperatorDashboardScreen extends StatefulWidget {
  final OperatorDeps deps;
  const OperatorDashboardScreen({super.key, required this.deps});

  @override
  State<OperatorDashboardScreen> createState() =>
      _OperatorDashboardScreenState();
}

class _OperatorDashboardScreenState extends State<OperatorDashboardScreen> {
  OperatorDashboardMetrics? _metrics;
  OperatorProfile? _profile;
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
      final results = await Future.wait([
        widget.deps.api.getOperatorDashboard(),
        widget.deps.api.getOperatorProfile(),
      ]);
      if (!mounted) return;
      setState(() {
        _metrics = results[0] as OperatorDashboardMetrics;
        _profile = results[1] as OperatorProfile;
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

  Future<void> _createDriverDialog() async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Driver Account'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Driver Name'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: emailCtrl,
                decoration: const InputDecoration(labelText: 'Driver Email'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneCtrl,
                decoration: const InputDecoration(labelText: 'Phone (Optional)'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration:
                    const InputDecoration(labelText: 'Password (min 8 chars)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await widget.deps.api.createDriver(
                email: emailCtrl.text.trim(),
                password: passCtrl.text,
                fullName: nameCtrl.text.trim(),
                phone: phoneCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx, true);
            },
            child: const Text('Create Driver'),
          ),
        ],
      ),
    );
    if (created == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Driver account created for live GPS & check-in.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_profile?.companyName ?? 'Operator Dashboard'),
        actions: [
          if (_metrics != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                  child: RsStatusBadge(status: _metrics!.verificationStatus)),
            ),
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
                          label: 'Revenue Today',
                          value: RsFormatters.currency(_metrics!.revenueToday),
                          icon: Icons.payments,
                          accentColor: RsColors.emerald,
                        ),
                        RsMetricCard(
                          label: 'Occupancy',
                          value:
                              '${_metrics!.occupancyPercent.toStringAsFixed(1)}%',
                          icon: Icons.event_seat,
                          accentColor: RsColors.primary,
                        ),
                        RsMetricCard(
                          label: 'Scheduled Trips',
                          value: '${_metrics!.activeTripsToday}',
                          icon: Icons.directions_bus,
                          accentColor: RsColors.sky,
                        ),
                        RsMetricCard(
                          label: 'Pending Check-ins',
                          value: '${_metrics!.pendingCheckIns}',
                          icon: Icons.qr_code_scanner,
                          accentColor: RsColors.amber,
                        ),
                      ],
                    ),
                    const SizedBox(height: RsSpacing.xl),
                    const RsSectionHeader(title: 'Company Profile & Rating'),
                    const SizedBox(height: RsSpacing.sm),
                    if (_profile != null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(RsSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_profile!.companyName,
                                  style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Text(
                                  'Reg #: ${_profile!.registrationNumber} • ${_profile!.contactPhone}'),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.star,
                                      size: 16, color: RsColors.amber),
                                  const SizedBox(width: 4),
                                  Text(
                                      '${_profile!.ratingAvg.toStringAsFixed(1)} (${_profile!.totalReviews} reviews)'),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: RsSpacing.lg),
                    RsPrimaryButton(
                      label: 'Add Driver GPS Login',
                      icon: Icons.person_add_alt_1,
                      onPressed: _createDriverDialog,
                    ),
                    const SizedBox(height: RsSpacing.md),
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
