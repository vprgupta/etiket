import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import '../../core/admin_deps.dart';

class VerificationsAndUsersScreen extends StatefulWidget {
  final AdminDeps deps;
  const VerificationsAndUsersScreen({super.key, required this.deps});

  @override
  State<VerificationsAndUsersScreen> createState() =>
      _VerificationsAndUsersScreenState();
}

class _VerificationsAndUsersScreenState
    extends State<VerificationsAndUsersScreen> {
  List<OperatorProfile> _operators = [];
  List<VehicleRecord> _vehicles = [];
  List<UserProfile> _users = [];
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
      final res = await Future.wait([
        widget.deps.api.listAdminOperators(),
        widget.deps.api.listAdminVehicles(),
        widget.deps.api.listAdminUsers(),
      ]);
      if (!mounted) return;
      setState(() {
        _operators = res[0] as List<OperatorProfile>;
        _vehicles = res[1] as List<VehicleRecord>;
        _users = res[2] as List<UserProfile>;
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
        title: const Text('Verification & Users'),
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
                    RsSectionHeader(title: 'Operators (${_operators.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final op in _operators) ...[
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(RsSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(op.companyName,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                  ),
                                  RsStatusBadge(status: op.verificationStatus),
                                ],
                              ),
                              Text('Reg: ${op.registrationNumber}'),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  FilledButton(
                                    onPressed: () async {
                                      await widget.deps.api.verifyOperator(
                                          operatorId: op.id,
                                          status: 'verified');
                                      _load();
                                    },
                                    child: const Text('Verify'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () async {
                                      await widget.deps.api.verifyOperator(
                                          operatorId: op.id,
                                          status: 'suspended');
                                      _load();
                                    },
                                    child: const Text('Suspend'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: RsSpacing.xl),
                    RsSectionHeader(title: 'Vehicles (${_vehicles.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final v in _vehicles) ...[
                      Card(
                        child: ListTile(
                          title: Text(
                              '${v.makeModel} (${v.registrationPlate})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${v.coachClass} • ${v.totalSeats} seats'),
                          trailing: v.verificationStatus == 'pending'
                              ? FilledButton(
                                  onPressed: () async {
                                    await widget.deps.api.verifyVehicle(
                                        vehicleId: v.id, status: 'verified');
                                    _load();
                                  },
                                  child: const Text('Approve'),
                                )
                              : RsStatusBadge(status: v.verificationStatus),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: RsSpacing.xl),
                    RsSectionHeader(title: 'User Accounts (${_users.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final u in _users) ...[
                      Card(
                        child: SwitchListTile(
                          value: u.isActive,
                          title: Text(u.fullName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${u.email} • ${u.role.name}'),
                          onChanged: (val) async {
                            await widget.deps.api.updateAdminUserStatus(
                                userId: u.id, isActive: val);
                            _load();
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
    );
  }
}
