import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../auth/auth_screen.dart';

class ProfileScreen extends StatefulWidget {
  final AppDependencies deps;
  const ProfileScreen({super.key, required this.deps});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _saving = false;
  String? _successMsg;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    widget.deps.sessionController.addListener(_syncFields);
    widget.deps.preferences.addListener(_rebuild);
    widget.deps.demoMode.addListener(_rebuild);
    _syncFields();
  }

  @override
  void dispose() {
    widget.deps.sessionController.removeListener(_syncFields);
    widget.deps.preferences.removeListener(_rebuild);
    widget.deps.demoMode.removeListener(_rebuild);
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  void _syncFields() {
    final user = widget.deps.sessionController.user;
    if (user != null) {
      _nameCtrl.text = user.fullName;
      _phoneCtrl.text = user.phone ?? '';
    }
    if (mounted) setState(() {});
  }

  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
      _successMsg = null;
    });
    try {
      await widget.deps.api.updateMe(
        fullName: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
      );
      if (mounted) {
        setState(() => _successMsg = 'Passenger details saved.');
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out?'),
        content: const Text(
            'You can sign back in anytime to view your tickets and arrival alarms.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.deps.api.logout();
      if (mounted) setState(() => _successMsg = null);
    }
  }

  Future<void> _showRefundHistorySheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _RefundHistorySheet(deps: widget.deps),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.deps.sessionController.user;
    final prefs = widget.deps.preferences;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Profile & Settings'),
      ),
      body: RsGradientBackground(
        child: ListView(
        padding: const EdgeInsets.all(RsSpacing.lg),
        children: [
          // 1. Authentication Section
          if (user == null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(RsSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Row(
                      children: [
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: const Color(0xFFF6EDE3),
                          child:
                              Icon(Icons.person_outline, color: RsColors.volcanic),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Guest Traveler',
                                  style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800)),
                              Text(
                                'Sign in to sync tickets, NPR refunds & alerts.',
                                style: TextStyle(
                                    fontSize: 12.5, color: RsColors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: RsSpacing.md),
                    RsPrimaryButton(
                      label: 'Sign In / Register',
                      icon: Icons.login,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AuthScreen(
                            deps: widget.deps,
                            onAuthenticated: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: RsColors.volcanic,
                  child: Text(
                    user.fullName.isNotEmpty
                        ? user.fullName[0].toUpperCase()
                        : 'R',
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
                title: Text(user.fullName,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                subtitle: Text(user.email),
                trailing: RsStatusBadge(status: user.role.name),
              ),
            ),
            const SizedBox(height: RsSpacing.lg),
            // 2. Passenger Details Section
            const RsSectionHeader(title: 'Passenger Details'),
            const SizedBox(height: RsSpacing.sm),
            if (_successMsg != null) ...[
              RsSuccessBanner(message: _successMsg!),
              const SizedBox(height: RsSpacing.sm),
            ],
            if (_error != null) ...[
              RsErrorBanner(
                isOffline: _error!.isOfflineOrNetwork,
                message: _error!.friendlyMessage,
              ),
              const SizedBox(height: RsSpacing.sm),
            ],
            Card(
              child: Padding(
                padding: const EdgeInsets.all(RsSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Full Name'),
                        validator: (v) =>
                            RsValidators.requiredField(v, label: 'Full Name'),
                      ),
                      const SizedBox(height: RsSpacing.sm),
                      TextFormField(
                        controller: _phoneCtrl,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          labelText: 'Mobile / WhatsApp Number',
                          hintText: '+9779800000000',
                        ),
                        validator: (v) =>
                            (v != null && v.trim().isNotEmpty)
                                ? RsValidators.phone(v)
                                : null,
                      ),
                      const SizedBox(height: RsSpacing.md),
                      RsPrimaryButton(
                        label: 'Save Passenger Details',
                        isLoading: _saving,
                        onPressed: _saveProfile,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: RsSpacing.xl),
          // 3. Language Section
          const RsSectionHeader(title: 'Language & Region'),
          const SizedBox(height: RsSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(RsSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: prefs.languageCode,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'App Language',
                      prefixIcon: Icon(Icons.language),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'en',
                          child: Text('English (Nepal • NPR)',
                              overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(
                          value: 'ne',
                          child: Text('नेपाली (Nepali • NPR)',
                              overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        prefs.setLanguage(v);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(v == 'ne'
                                ? 'Language preference set to नेपाली (NPR).'
                                : 'Language preference set to English (NPR).'),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: RsSpacing.xl),
          // 4. Notifications Section
          const RsSectionHeader(title: 'Notification Preferences'),
          const SizedBox(height: RsSpacing.sm),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: prefs.whatsappPickupAlerts,
                  title: const Text('WhatsApp Pickup Alerts',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text(
                      'Default opt-in when booking seats for pickup alerts'),
                  onChanged: (v) => prefs.setNotificationPrefs(whatsapp: v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: prefs.routeAreaAlarm,
                  title: const Text('Route Area Arrival Alarm',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text(
                      'Default wake-up alarm when coach reaches your stop'),
                  onChanged: (v) => prefs.setNotificationPrefs(alarm: v),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  value: prefs.tripStatusUpdates,
                  title: const Text('Departure & Gate Updates',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: const Text('Delay, platform & boarding notifications'),
                  onChanged: (v) => prefs.setNotificationPrefs(updates: v),
                ),
              ],
            ),
          ),

          const SizedBox(height: RsSpacing.xl),
          // 5. Payments & Refunds Section
          const RsSectionHeader(title: 'Payments & Refunds (NPR)'),
          const SizedBox(height: RsSpacing.sm),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(RsSpacing.md),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: prefs.preferredPaymentMethod,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Default Payment Method',
                      prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                    ),
                    items: const [
                      DropdownMenuItem(
                          value: 'esewa',
                          child: Text('eSewa Wallet (NPR)',
                              overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(
                          value: 'khalti',
                          child: Text('Khalti Wallet (NPR)',
                              overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(
                          value: 'card_gateway',
                          child: Text('ConnectIPS / Visa / Mastercard',
                              overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) {
                      if (v != null) prefs.setPreferredPaymentMethod(v);
                    },
                  ),
                  if (user != null) ...[
                    const SizedBox(height: RsSpacing.sm),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.currency_exchange,
                          color: RsColors.volcanic),
                      title: const Text('View NPR Refund Status',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle:
                          const Text('Track pending & processed refunds'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _showRefundHistorySheet,
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: RsSpacing.xl),
          // 6. Account Settings & Mode
          const RsSectionHeader(title: 'Account & App Settings'),
          const SizedBox(height: RsSpacing.sm),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  value: widget.deps.demoMode.enabled,
                  title: const Text('Interactive Demo Mode',
                      style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(widget.deps.demoMode.enabled
                      ? 'Using simulated local demo data'
                      : 'Connected to live RideSeat API (${ApiConfig.baseUrl})'),
                  onChanged: (v) {
                    if (v) {
                      widget.deps.enableDemoMode();
                    } else {
                      widget.deps.disableDemoMode();
                    }
                  },
                ),
                const Divider(height: 1),
                const ListTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('RideSeat Passenger Mobile'),
                  subtitle: Text('Version 1.0.0 • Glacier Signal Design'),
                ),
              ],
            ),
          ),
          if (user != null) ...[
            const SizedBox(height: RsSpacing.lg),
            RsSecondaryButton(
              label: 'Sign Out',
              icon: Icons.logout,
              onPressed: _confirmSignOut,
            ),
          ],
          const SizedBox(height: RsSpacing.xl),
        ],
      ),
      ),
    );
  }
}

class _RefundHistorySheet extends StatefulWidget {
  final AppDependencies deps;
  const _RefundHistorySheet({required this.deps});

  @override
  State<_RefundHistorySheet> createState() => _RefundHistorySheetState();
}

class _RefundHistorySheetState extends State<_RefundHistorySheet> {
  List<RefundRecord> _refunds = [];
  bool _loading = true;
  ApiException? _error;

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
      final list = await widget.deps.api.listRefunds();
      if (mounted) {
        setState(() {
          _refunds = list;
          _loading = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.55,
      minChildSize: 0.35,
      maxChildSize: 0.85,
      expand: false,
      builder: (_, scrollCtrl) => Padding(
        padding: const EdgeInsets.all(RsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Refund History',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: RsSpacing.md),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? RsErrorState(
                          isOffline: _error!.isOfflineOrNetwork,
                          message: _error!.friendlyMessage,
                          onRetry: _load,
                        )
                      : _refunds.isEmpty
                          ? const RsEmptyState(
                              icon: Icons.receipt_long_outlined,
                              title: 'No refunds requested',
                              message:
                                  'Cancelled ticket refunds in NPR will appear here.',
                            )
                          : ListView.separated(
                              controller: scrollCtrl,
                              itemCount: _refunds.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, idx) {
                                final r = _refunds[idx];
                                return Card(
                                  child: ListTile(
                                    title: Text(
                                        RsFormatters.currency(r.amount),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    subtitle: Text(
                                        '${r.reason} • ${RsFormatters.dateTimeShort(r.createdAt)}'),
                                    trailing: RsStatusBadge(status: r.status),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
