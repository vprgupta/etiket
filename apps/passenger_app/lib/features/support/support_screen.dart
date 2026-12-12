import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../auth/auth_screen.dart';

class SupportScreen extends StatefulWidget {
  final AppDependencies deps;
  final VoidCallback? onExploreTrips;

  const SupportScreen({
    super.key,
    required this.deps,
    this.onExploreTrips,
  });

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _category = 'refund';
  String? _selectedBookingId;
  List<BookingRecord> _bookings = [];
  List<SupportTicket> _tickets = [];
  List<RefundRecord> _refunds = [];
  bool _loading = false;
  bool _submitting = false;
  ApiException? _error;
  String? _successMessage;

  static const _faqs = [
    (
      'How long are selected seats locked during checkout?',
      'Selected seats are held exclusively for 10 minutes. Complete payment within the countdown before the lock expires and returns the seats to inventory.'
    ),
    (
      'How do NPR cancellations and refunds work?',
      'Cancelling a confirmed ticket releases your seats immediately and creates a 90% refund request (processed back via eSewa, Khalti, or Card within 3–5 business days).'
    ),
    (
      'When does the WhatsApp pickup message send?',
      'When your coach transmits live GPS within 3 km of your selected boarding stop, RideSeat automatically dispatches a single pickup reminder to your WhatsApp number.'
    ),
    (
      'How does the route area wake-up alarm work?',
      'Keep trip tracking armed on your booking. When the bus enters your chosen radius (1 km, 2 km, or 5 km) around your drop-off stop, your phone plays an alert and vibrates.'
    ),
  ];

  @override
  void initState() {
    super.initState();
    widget.deps.sessionController.addListener(_refreshIfAuth);
    widget.deps.demoMode.addListener(_refreshIfAuth);
    _refreshIfAuth();
  }

  @override
  void dispose() {
    widget.deps.sessionController.removeListener(_refreshIfAuth);
    widget.deps.demoMode.removeListener(_refreshIfAuth);
    _subjectCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _refreshIfAuth() {
    if (widget.deps.sessionController.isAuthenticated) {
      _loadSupportData();
    } else if (mounted) {
      setState(() {
        _tickets = [];
        _bookings = [];
        _refunds = [];
        _selectedBookingId = null;
        _error = null;
      });
    }
  }

  Future<void> _loadSupportData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.deps.api.listSupportTickets(),
        widget.deps.api.listMyBookings(),
        widget.deps.api.listRefunds(),
      ]);
      if (!mounted) return;
      setState(() {
        _tickets = results[0] as List<SupportTicket>;
        _bookings = results[1] as List<BookingRecord>;
        _refunds = results[2] as List<RefundRecord>;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _submitTicket() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
      _successMessage = null;
    });
    try {
      await widget.deps.api.createSupportTicket(
        category: _category,
        subject: _subjectCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        bookingId: _selectedBookingId,
      );
      _subjectCtrl.clear();
      _descCtrl.clear();
      if (mounted) {
        setState(() {
          _successMessage =
              'Support ticket submitted. Our team will review your request shortly.';
        });
      }
      await _loadSupportData();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _selectHelpTopic(String category, String subjectPreset) {
    setState(() {
      _category = category;
      _subjectCtrl.text = subjectPreset;
      _successMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAuth = widget.deps.sessionController.isAuthenticated;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('Help & Support'),
        actions: [
          if (isAuth)
            IconButton(
              onPressed: _loadSupportData,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh tickets & refunds',
            ),
        ],
      ),
      body: RsGradientBackground(
        child: ListView(
        padding: const EdgeInsets.all(RsSpacing.lg),
        children: [
          const RsSectionHeader(
            title: 'Quick Help Topics',
            subtitle: 'Tap a topic for instant assistance or to pre-fill a ticket',
          ),
          const SizedBox(height: RsSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _QuickHelpCard(
                  icon: Icons.confirmation_num_outlined,
                  title: 'Booking Help',
                  subtitle: 'Seat holds & boarding',
                  onTap: () => _selectHelpTopic(
                      'delay', 'Assistance with my bus booking'),
                ),
              ),
              const SizedBox(width: RsSpacing.sm),
              Expanded(
                child: _QuickHelpCard(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Payment & Refund',
                  subtitle: 'eSewa / Khalti / Card',
                  onTap: () => _selectHelpTopic(
                      'refund', 'Payment or NPR refund inquiry'),
                ),
              ),
            ],
          ),
          const SizedBox(height: RsSpacing.xl),
          const RsSectionHeader(
            title: 'Frequently Asked Questions',
            subtitle: 'Policies, seat locks, NPR refunds & arrival alerts',
          ),
          const SizedBox(height: RsSpacing.sm),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _faqs.length; i++) ...[
                  ExpansionTile(
                    title: Text(
                      _faqs[i].$1,
                      style: const TextStyle(
                          fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      Text(
                        _faqs[i].$2,
                        style: const TextStyle(
                            fontSize: 13,
                            height: 1.4,
                            color: RsColors.inkMuted),
                      ),
                    ],
                  ),
                  if (i < _faqs.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
          const SizedBox(height: RsSpacing.xl),
          if (!isAuth)
            RsEmptyState(
              icon: Icons.support_agent,
              title: 'Sign in for Booking & Refund Support',
              message:
                  'Sign in to link a ticket to your booking, track eSewa/Khalti refunds, and see live agent replies.',
              action: RsPrimaryButton(
                label: 'Sign In to Open Ticket',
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
              secondaryAction: TextButton.icon(
                onPressed: widget.deps.enableDemoMode,
                icon: const Icon(Icons.science_outlined),
                label: const Text('Try Demo Support Desk'),
              ),
            )
          else ...[
            if (_error != null) ...[
              RsErrorBanner(
                isOffline: _error!.isOfflineOrNetwork,
                message: _error!.friendlyMessage,
                onRetry: _loadSupportData,
              ),
              const SizedBox(height: RsSpacing.md),
            ],
            if (_successMessage != null) ...[
              RsSuccessBanner(message: _successMessage!),
              const SizedBox(height: RsSpacing.md),
            ],
            const RsSectionHeader(title: 'Open a Support Ticket'),
            const SizedBox(height: RsSpacing.sm),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(RsSpacing.lg),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _category,
                        decoration:
                            const InputDecoration(labelText: 'Category'),
                        items: const [
                          DropdownMenuItem(
                              value: 'refund',
                              child: Text('Payment / NPR Refund')),
                          DropdownMenuItem(
                              value: 'delay',
                              child: Text('Bus Delay / Boarding Help')),
                          DropdownMenuItem(
                              value: 'vehicle_quality',
                              child: Text('Vehicle Quality / Amenities')),
                          DropdownMenuItem(
                              value: 'dispute', child: Text('Booking Dispute')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _category = v);
                        },
                      ),
                      if (_bookings.isNotEmpty) ...[
                        const SizedBox(height: RsSpacing.sm),
                        DropdownButtonFormField<String?>(
                          initialValue: _selectedBookingId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                              labelText: 'Related Booking (Optional)'),
                          items: [
                            const DropdownMenuItem(
                                value: null, child: Text('No specific booking')),
                            ..._bookings.map(
                              (b) => DropdownMenuItem(
                                value: b.id,
                                child: Text(
                                    '${b.bookingReference} • ${b.originCity} → ${b.destinationCity}'),
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _selectedBookingId = v),
                        ),
                      ],
                      const SizedBox(height: RsSpacing.sm),
                      TextFormField(
                        controller: _subjectCtrl,
                        decoration:
                            const InputDecoration(labelText: 'Subject'),
                        validator: (v) =>
                            RsValidators.requiredField(v, label: 'Subject'),
                      ),
                      const SizedBox(height: RsSpacing.sm),
                      TextFormField(
                        controller: _descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                            labelText: 'Describe the issue'),
                        validator: (v) => (v == null || v.trim().length < 5)
                            ? 'Please provide at least 5 characters'
                            : null,
                      ),
                      const SizedBox(height: RsSpacing.md),
                      RsPrimaryButton(
                        label: 'Submit Support Request',
                        isLoading: _submitting,
                        onPressed: _submitTicket,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: RsSpacing.xl),
            RsSectionHeader(title: 'Refund Requests (${_refunds.length})'),
            const SizedBox(height: RsSpacing.sm),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_refunds.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(RsSpacing.lg),
                  child: Text(
                    'No refund requests found for your account.',
                    style: TextStyle(color: RsColors.inkMuted),
                  ),
                ),
              )
            else
              for (final r in _refunds) ...[
                Card(
                  child: ListTile(
                    title: Text(RsFormatters.currency(r.amount),
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                        '${r.reason} • ${RsFormatters.dateTimeShort(r.createdAt)}'),
                    trailing: RsStatusBadge(status: r.status),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: RsSpacing.xl),
            RsSectionHeader(title: 'Your Support Tickets (${_tickets.length})'),
            const SizedBox(height: RsSpacing.sm),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_tickets.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(RsSpacing.lg),
                  child: Text(
                    'No support tickets filed yet.',
                    style: TextStyle(color: RsColors.inkMuted),
                  ),
                ),
              )
            else
              for (final t in _tickets) ...[
                Card(
                  child: ListTile(
                    title: Text(t.subject,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${t.category} • ${RsFormatters.dateTimeShort(t.createdAt)}'
                      '${t.resolutionNotes != null ? '\nNote: ${t.resolutionNotes}' : ''}',
                    ),
                    trailing: RsStatusBadge(status: t.status),
                  ),
                ),
                const SizedBox(height: 8),
              ],
          ],
        ],
      ),
      ),
    );
  }
}

class _QuickHelpCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickHelpCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(RsRadii.lg),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RsSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: RsColors.signalOrange, size: 22),
              const SizedBox(height: 8),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w800, fontSize: 13.5)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 11.5, color: RsColors.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
