import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/admin_deps.dart';

class GovernanceAuditScreen extends StatefulWidget {
  final AdminDeps deps;
  const GovernanceAuditScreen({super.key, required this.deps});

  @override
  State<GovernanceAuditScreen> createState() => _GovernanceAuditScreenState();
}

class _GovernanceAuditScreenState extends State<GovernanceAuditScreen> {
  List<BookingRecord> _bookings = [];
  List<RefundRecord> _refunds = [];
  List<SupportTicket> _disputes = [];
  List<AuditLogEntry> _logs = [];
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
        widget.deps.api.listAdminBookings(),
        widget.deps.api.listRefunds(),
        widget.deps.api.listAdminDisputes(),
        widget.deps.api.listAuditLogs(),
      ]);
      if (!mounted) return;
      setState(() {
        _bookings = res[0] as List<BookingRecord>;
        _refunds = res[1] as List<RefundRecord>;
        _disputes = res[2] as List<SupportTicket>;
        _logs = res[3] as List<AuditLogEntry>;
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
        title: const Text('Oversight & Audit Logs'),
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
                    RsSectionHeader(title: 'Refund Queue (${_refunds.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final r in _refunds) ...[
                      Card(
                        child: ListTile(
                          title: Text(RsFormatters.currency(r.amount),
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800)),
                          subtitle: Text(r.reason),
                          trailing: r.status == 'pending'
                              ? FilledButton(
                                  onPressed: () async {
                                    await widget.deps.api.processRefund(
                                        refundId: r.id, status: 'processed');
                                    _load();
                                  },
                                  child: const Text('Process'),
                                )
                              : RsStatusBadge(status: r.status),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: RsSpacing.xl),
                    RsSectionHeader(title: 'Disputes (${_disputes.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final d in _disputes) ...[
                      Card(
                        child: ListTile(
                          title: Text(d.subject,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(d.description),
                          trailing: d.status == 'open'
                              ? FilledButton(
                                  onPressed: () async {
                                    await widget.deps.api.resolveDispute(
                                      ticketId: d.id,
                                      status: 'resolved',
                                      resolutionNotes: 'Resolved by admin review',
                                    );
                                    _load();
                                  },
                                  child: const Text('Resolve'),
                                )
                              : RsStatusBadge(status: d.status),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: RsSpacing.xl),
                    RsSectionHeader(
                        title: 'Recent Bookings (${_bookings.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final b in _bookings.take(10)) ...[
                      Card(
                        child: ListTile(
                          title: Text(
                              '${b.bookingReference} • ${b.originCity} → ${b.destinationCity}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(RsFormatters.currency(b.totalAmount,
                              currencyCode: b.currency)),
                          trailing: RsStatusBadge(status: b.status),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: RsSpacing.xl),
                    RsSectionHeader(title: 'Immutable Audit Logs (${_logs.length})'),
                    const SizedBox(height: RsSpacing.sm),
                    for (final l in _logs.take(20)) ...[
                      Card(
                        child: ListTile(
                          dense: true,
                          title: Text('${l.action} (${l.resourceType})',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                              '${l.actorRole} • ${RsFormatters.dateTimeShort(l.createdAt)}'),
                        ),
                      ),
                      const SizedBox(height: 6),
                    ],
                  ],
                ),
    );
  }
}
