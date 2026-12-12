import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../auth/auth_screen.dart';
import '../tracking/live_tracking_screen.dart';

class MyTripsScreen extends StatefulWidget {
  final AppDependencies deps;
  final VoidCallback? onExploreTrips;

  const MyTripsScreen({
    super.key,
    required this.deps,
    this.onExploreTrips,
  });

  @override
  State<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends State<MyTripsScreen> {
  List<BookingRecord> _bookings = [];
  bool _loading = false;
  ApiException? _error;
  String _filter = 'all'; // 'all' | 'upcoming' | 'cancelled'

  @override
  void initState() {
    super.initState();
    widget.deps.sessionController.addListener(_onSessionChanged);
    widget.deps.demoMode.addListener(_onSessionChanged);
    if (widget.deps.sessionController.isAuthenticated) {
      _load();
    }
  }

  @override
  void dispose() {
    widget.deps.sessionController.removeListener(_onSessionChanged);
    widget.deps.demoMode.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (widget.deps.sessionController.isAuthenticated) {
      _load();
    } else if (mounted) {
      setState(() {
        _bookings = [];
        _error = null;
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.deps.api.listMyBookings();
      if (!mounted) return;
      setState(() {
        _bookings = list;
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

  List<BookingRecord> get _filteredBookings {
    if (_filter == 'upcoming') {
      return _bookings
          .where((b) =>
              b.status == 'confirmed' ||
              b.status == 'checked_in' ||
              b.status == 'pending_payment')
          .toList();
    }
    if (_filter == 'cancelled') {
      return _bookings
          .where((b) => b.status == 'cancelled' || b.status == 'expired')
          .toList();
    }
    return _bookings;
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.deps.sessionController.isAuthenticated) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: const Color(0xFFF8F1E9),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: RsColors.volcanic,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('My Trips'),
        ),
        body: RsGradientBackground(
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(RsSpacing.lg),
          child: Column(
            children: [
              RsEmptyState(
                icon: Icons.confirmation_num_outlined,
                title: 'Sign in to access your tickets',
                message:
                    'View QR boarding passes, live bus tracking, WhatsApp pickup alerts, and arrival alarms in one place.',
                action: RsPrimaryButton(
                  label: 'Sign In / Create Account',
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
                secondaryAction: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.onExploreTrips != null)
                      RsSecondaryButton(
                        label: 'Browse Nepal Routes',
                        icon: Icons.explore_outlined,
                        onPressed: widget.onExploreTrips,
                      ),
                    const SizedBox(height: RsSpacing.sm),
                    TextButton.icon(
                      onPressed: widget.deps.enableDemoMode,
                      icon: const Icon(Icons.science_outlined),
                      label: const Text('Preview Sample Ticket in Demo Mode'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        ),
      );
    }

    final items = _filteredBookings;

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text('My Trips & Tickets'),
        actions: [
          IconButton(onPressed: _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: RsGradientBackground(
        child: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ListView(
                    padding: const EdgeInsets.all(RsSpacing.lg),
                    children: [
                      RsErrorState(
                        isOffline: _error!.isOfflineOrNetwork,
                        message: _error!.friendlyMessage,
                        onRetry: _load,
                      ),
                    ],
                  )
                : _bookings.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(RsSpacing.lg),
                        children: [
                          RsEmptyState(
                            icon: Icons.luggage_outlined,
                            title: 'No trips booked yet',
                            message:
                                'Once you lock seats and confirm payment, your QR boarding pass and live arrival alarm will appear here.',
                            action: RsPrimaryButton(
                              label: 'Find a Bus Route',
                              icon: Icons.search,
                              onPressed: widget.onExploreTrips,
                            ),
                            secondaryAction: RsSecondaryButton(
                              label: 'Refresh Bookings',
                              icon: Icons.refresh,
                              onPressed: _load,
                            ),
                          ),
                          const SizedBox(height: RsSpacing.md),
                          Card(
                            child: const Padding(
                              padding: EdgeInsets.all(RsSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Included with every RideSeat booking',
                                    style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    '• Verified QR boarding pass (issued after server payment confirmation)\n'
                                    '• Automatic WhatsApp notification when the bus nears your pickup stop\n'
                                    '• Wake-up alarm when approaching your selected route stop',
                                    style: TextStyle(
                                        fontSize: 13,
                                        height: 1.45,
                                        color: RsColors.inkMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                                horizontal: RsSpacing.lg,
                                vertical: RsSpacing.sm),
                            color: RsColors.surface,
                            child: Wrap(
                              spacing: 8,
                              children: [
                                ChoiceChip(
                                  label: Text('All (${_bookings.length})'),
                                  selected: _filter == 'all',
                                  onSelected: (_) =>
                                      setState(() => _filter = 'all'),
                                ),
                                ChoiceChip(
                                  label: const Text('Upcoming'),
                                  selected: _filter == 'upcoming',
                                  onSelected: (_) =>
                                      setState(() => _filter = 'upcoming'),
                                ),
                                ChoiceChip(
                                  label: const Text('Cancelled'),
                                  selected: _filter == 'cancelled',
                                  onSelected: (_) =>
                                      setState(() => _filter = 'cancelled'),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: items.isEmpty
                                ? RsEmptyState(
                                    icon: Icons.filter_list_off,
                                    title: 'No $_filter trips',
                                    message:
                                        'Switch filter to All to view your other bookings.',
                                    action: RsSecondaryButton(
                                      label: 'Show All Trips',
                                      onPressed: () =>
                                          setState(() => _filter = 'all'),
                                    ),
                                  )
                                : ListView.separated(
                                    padding:
                                        const EdgeInsets.all(RsSpacing.lg),
                                    itemCount: items.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: RsSpacing.md),
                                    itemBuilder: (_, idx) {
                                      final b = items[idx];
                                      return Card(
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(RsRadii.lg),
                                          onTap: () =>
                                              Navigator.of(context).push(
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  TicketDetailScreen(
                                                deps: widget.deps,
                                                booking: b,
                                                onUpdated: _load,
                                              ),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(
                                                RsSpacing.lg),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Expanded(
                                                      child: Text(
                                                        b.bookingReference,
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 15,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    RsStatusBadge(
                                                        status: b.status),
                                                  ],
                                                ),
                                                const SizedBox(height: 8),
                                                Text(
                                                  '${b.originCity} → ${b.destinationCity}',
                                                  style: const TextStyle(
                                                    fontSize: 17,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  '${RsFormatters.dateTimeShort(b.departureTime)} • ${b.operatorName}',
                                                  style: const TextStyle(
                                                      fontSize: 13,
                                                      color: RsColors.inkMuted),
                                                ),
                                                const SizedBox(height: 10),
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment
                                                          .spaceBetween,
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        'Seats: ${b.passengers.map((p) => p.seatCode).join(", ")}',
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color:
                                                              RsColors.volcanic,
                                                        ),
                                                      ),
                                                    ),
                                                    Text(
                                                      RsFormatters.currency(
                                                          b.totalAmount,
                                                          currencyCode:
                                                              b.currency),
                                                      style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800),
                                                    ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
      ),
      ),
    );
  }
}

class TicketDetailScreen extends StatefulWidget {
  final AppDependencies deps;
  final BookingRecord booking;
  final VoidCallback onUpdated;

  const TicketDetailScreen({
    super.key,
    required this.deps,
    required this.booking,
    required this.onUpdated,
  });

  @override
  State<TicketDetailScreen> createState() => _TicketDetailScreenState();
}

class _TicketDetailScreenState extends State<TicketDetailScreen> {
  late BookingRecord _booking;
  bool _busy = false;
  ApiException? _error;
  String? _successMsg;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
  }

  Future<void> _cancelBooking() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: const Text(
          'Your seats will be released and a 90% refund request will be submitted.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep Ticket')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() {
      _busy = true;
      _error = null;
      _successMsg = null;
    });
    try {
      final updated = await widget.deps.api.cancelBooking(_booking.id);
      if (!mounted) return;
      setState(() {
        _booking = updated;
        _successMsg =
            'Booking cancelled and refund request queued for processing.';
      });
      widget.onUpdated();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Ticket ${_booking.bookingReference}'),
      ),
      body: RsGradientBackground(
        child: SingleChildScrollView(
        padding: const EdgeInsets.all(RsSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_successMsg != null) ...[
              RsSuccessBanner(message: _successMsg!),
              const SizedBox(height: RsSpacing.md),
            ],
            if (_error != null) ...[
              RsErrorBanner(
                isOffline: _error!.isOfflineOrNetwork,
                message: _error!.friendlyMessage,
              ),
              const SizedBox(height: RsSpacing.md),
            ],
            RsTicketQrCard(booking: _booking),
            const SizedBox(height: RsSpacing.lg),
            RsPrimaryButton(
              label: 'Track Coach & Arrival Alarm',
              icon: Icons.my_location,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => LiveTrackingScreen(
                    deps: widget.deps,
                    tripId: _booking.tripId,
                    routeTitle:
                        '${_booking.originCity} → ${_booking.destinationCity}',
                    booking: _booking,
                  ),
                ),
              ),
            ),
            if (_booking.status == 'confirmed') ...[
              const SizedBox(height: RsSpacing.md),
              RsSecondaryButton(
                label:
                    _busy ? 'Cancelling...' : 'Cancel Booking & Request Refund',
                icon: Icons.cancel_outlined,
                onPressed: _busy ? null : _cancelBooking,
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }
}
