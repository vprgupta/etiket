import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';

class PassengerStopsCheckoutScreen extends StatefulWidget {
  final AppDependencies deps;
  final TripDetail trip;
  final SeatHold hold;
  final List<TripSeat> selectedSeats;

  const PassengerStopsCheckoutScreen({
    super.key,
    required this.deps,
    required this.trip,
    required this.hold,
    required this.selectedSeats,
  });

  @override
  State<PassengerStopsCheckoutScreen> createState() =>
      _PassengerStopsCheckoutScreenState();
}

class _PassengerStopsCheckoutScreenState
    extends State<PassengerStopsCheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late String _boardingStopId;
  late String _dropoffStopId;
  late String _alarmStopId;
  late final List<bool> _isSelfPassenger;
  late final List<TextEditingController> _nameCtrls;
  late final List<TextEditingController> _ageCtrls;
  late final List<String> _genders;
  late final TextEditingController _whatsappPhoneCtrl;
  bool _whatsappOptIn = true;
  bool _alarmEnabled = true;
  double _alarmRadiusKm = 2.0;

  late Duration _remaining;
  Timer? _timer;
  bool _submitting = false;
  ApiException? _error;
  BookingRecord? _confirmedBooking;
  late String _paymentProvider;

  @override
  void initState() {
    super.initState();
    final user = widget.deps.sessionController.user;
    final hasProfileName = (user?.fullName.trim() ?? '').isNotEmpty;

    _boardingStopId = widget.trip.stops.first.id;
    _dropoffStopId = widget.trip.stops.last.id;
    _alarmStopId = widget.trip.stops.last.id;
    _whatsappOptIn = widget.deps.preferences.whatsappPickupAlerts;
    _alarmEnabled = widget.deps.preferences.routeAreaAlarm;
    _paymentProvider = widget.deps.preferences.preferredPaymentMethod;
    if (_paymentProvider != 'esewa' &&
        _paymentProvider != 'khalti' &&
        _paymentProvider != 'card_gateway') {
      _paymentProvider = 'esewa';
    }
    _whatsappPhoneCtrl = TextEditingController(text: user?.phone ?? '');

    _isSelfPassenger = List.generate(
      widget.selectedSeats.length,
      (i) => i == 0 && hasProfileName,
    );
    _nameCtrls = List.generate(
      widget.selectedSeats.length,
      (i) => TextEditingController(
        text: (i == 0 && hasProfileName) ? user!.fullName : '',
      ),
    );
    _ageCtrls = List.generate(
      widget.selectedSeats.length,
      (_) => TextEditingController(text: '28'),
    );
    _genders = List.generate(widget.selectedSeats.length, (_) => 'other');

    _remaining = widget.hold.expiresAt.difference(DateTime.now().toUtc());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remaining = widget.hold.expiresAt.difference(DateTime.now().toUtc());
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _whatsappPhoneCtrl.dispose();
    for (final c in _nameCtrls) {
      c.dispose();
    }
    for (final c in _ageCtrls) {
      c.dispose();
    }
    super.dispose();
  }

  void _setSelfMode(int index, bool useSelf) {
    final user = widget.deps.sessionController.user;
    final profileName = user?.fullName.trim() ?? '';
    setState(() {
      _isSelfPassenger[index] = useSelf;
      if (useSelf && profileName.isNotEmpty) {
        _nameCtrls[index].text = profileName;
        if (_ageCtrls[index].text.trim().isEmpty) {
          _ageCtrls[index].text = '28';
        }
      } else if (!useSelf && _nameCtrls[index].text.trim() == profileName) {
        _nameCtrls[index].clear();
      }
    });
  }

  Future<void> _submitAndPay() async {
    if (_remaining.isNegative) {
      setState(() => _error = const ApiException(
          statusCode: 409,
          message:
              'Your 10-minute seat lock expired. Please re-select your seats.'));
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final user = widget.deps.sessionController.user;
      final passengers = <PassengerInput>[];
      for (var i = 0; i < widget.selectedSeats.length; i++) {
        final name = _isSelfPassenger[i] &&
                (user?.fullName.trim().isNotEmpty ?? false)
            ? user!.fullName.trim()
            : _nameCtrls[i].text.trim();
        final age = int.tryParse(_ageCtrls[i].text.trim()) ?? 28;
        passengers.add(
          PassengerInput(
            seatCode: widget.selectedSeats[i].seatCode,
            fullName: name,
            age: age,
            gender: _genders[i],
          ),
        );
      }

      final alarmStop = widget.trip.stops.firstWhere(
        (s) => s.id == _alarmStopId,
        orElse: () => widget.trip.stops.last,
      );

      // 1. Create pending booking on server
      final pendingBooking = await widget.deps.api.createBooking(
        holdId: widget.hold.id,
        boardingStopId: _boardingStopId,
        dropoffStopId: _dropoffStopId,
        passengers: passengers,
        whatsappOptIn: _whatsappOptIn,
        whatsappPhone: _whatsappPhoneCtrl.text.trim(),
        alarmEnabled: _alarmEnabled,
        alarmRadiusKm: _alarmRadiusKm,
        alarmAreaName: '${alarmStop.name} (${alarmStop.city})',
        alarmLatitude: alarmStop.latitude,
        alarmLongitude: alarmStop.longitude,
      );

      // 2. Initiate server payment intent
      final intent = await widget.deps.api.createPaymentIntent(
        bookingId: pendingBooking.id,
        provider: _paymentProvider,
      );

      // 3. Server-verified confirmation
      final confirmed = await widget.deps.api.confirmPayment(
        paymentId: intent.id,
        verificationToken: intent.providerIntentId,
        signature: intent.clientChallengeToken ?? '',
      );

      if (!confirmed.isConfirmed) {
        throw const ApiException(
          statusCode: 402,
          message: 'Payment was not confirmed by the server.',
        );
      }

      if (!mounted) return;
      _timer?.cancel();
      setState(() => _confirmedBooking = confirmed);
    } on ApiException catch (e) {
      setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _stopName(String id) {
    for (final s in widget.trip.stops) {
      if (s.id == id) return s.name;
    }
    return widget.trip.destinationCity;
  }

  @override
  Widget build(BuildContext context) {
    if (_confirmedBooking != null) {
      return Scaffold(
        extendBodyBehindAppBar: true,
        backgroundColor: const Color(0xFFF8F1E9),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: RsColors.volcanic,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('Booking Confirmed'),
        ),
        body: RsGradientBackground(
          child: SingleChildScrollView(
          padding: const EdgeInsets.all(RsSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(RsSpacing.lg),
                decoration: BoxDecoration(
                  color: RsColors.successSoft,
                  borderRadius: BorderRadius.circular(RsRadii.lg),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified, color: RsColors.success),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Payment verified by server. Your digital boarding pass is ready.',
                        style: TextStyle(
                          color: RsColors.volcanic,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: RsSpacing.lg),
              RsTicketQrCard(booking: _confirmedBooking!),
              const SizedBox(height: RsSpacing.xl),
              RsPrimaryButton(
                label: 'Done',
                onPressed: () =>
                    Navigator.of(context).popUntil((r) => r.isFirst),
              ),
            ],
          ),
        ),
        ),
      );
    }

    final seatTotal =
        widget.selectedSeats.fold(0.0, (sum, s) => sum + s.fare);
    final serviceFee = seatTotal * 0.05;
    final tax = seatTotal * 0.08;
    final grandTotal = seatTotal + serviceFee + tax;
    final isLowTime = _remaining.inMinutes < 2;
    final user = widget.deps.sessionController.user;
    final hasProfile = (user?.fullName.trim() ?? '').isNotEmpty;

    return Scaffold(
      body: Container(
        // Smooth Warm Sandstone gradient from top down to half-screen, fading into clean surface
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8C5A2),
              Color(0xFFF5E9DC),
              Color(0xFFF8F1E9),
              Color(0xFFF8F1E9),
            ],
            stops: [0.0, 0.34, 0.54, 1.0],
          ),
        ),
        child: SafeArea(
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // Transparent Top Bar sitting over the Glacier-Ice Gradient
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.arrow_back,
                            color: RsColors.volcanic),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Passengers & Checkout',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: RsColors.volcanic,
                              ),
                            ),
                            Text(
                              '${widget.trip.originCity} → ${widget.trip.destinationCity} • ${widget.selectedSeats.map((s) => s.seatCode).join(", ")}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF5A493C),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isLowTime
                              ? RsColors.errorSoft
                              : RsColors.warningSoft,
                          borderRadius: BorderRadius.circular(RsRadii.pill),
                          border: Border.all(
                            color: isLowTime
                                ? RsColors.error.withValues(alpha: 0.4)
                                : const Color(0xFFE5C687),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: isLowTime
                                  ? RsColors.error
                                  : const Color(0xFF916114),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              RsFormatters.countdown(_remaining),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: isLowTime
                                    ? RsColors.error
                                    : const Color(0xFF916114),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Scrollable Cards
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          RsErrorBanner(
                            isOffline: _error!.isOfflineOrNetwork,
                            message: _error!.friendlyMessage,
                          ),
                          const SizedBox(height: RsSpacing.md),
                        ],

                        // 1. Boarding & Drop-off Points
                        const RsSectionHeader(
                            title: 'Boarding & Drop-off Points'),
                        const SizedBox(height: RsSpacing.sm),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(RsSpacing.lg),
                            child: Column(
                              children: [
                                DropdownButtonFormField<String>(
                                  initialValue: _boardingStopId,
                                  decoration: const InputDecoration(
                                    labelText: 'Boarding Stop',
                                    prefixIcon: Icon(Icons.trip_origin),
                                  ),
                                  items: widget.trip.stops
                                      .take(widget.trip.stops.length - 1)
                                      .map((s) => DropdownMenuItem(
                                            value: s.id,
                                            child: Text('${s.name} (${s.city})',
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _boardingStopId = v);
                                    }
                                  },
                                ),
                                const SizedBox(height: RsSpacing.md),
                                DropdownButtonFormField<String>(
                                  initialValue: _dropoffStopId,
                                  decoration: const InputDecoration(
                                    labelText: 'Drop-off Stop',
                                    prefixIcon: Icon(Icons.location_on),
                                  ),
                                  items: widget.trip.stops
                                      .skip(1)
                                      .map((s) => DropdownMenuItem(
                                            value: s.id,
                                            child: Text('${s.name} (${s.city})',
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() {
                                        _dropoffStopId = v;
                                        _alarmStopId = v;
                                      });
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: RsSpacing.xl),

                        // 2. Smart WhatsApp & Route Area Alarm
                        const RsSectionHeader(
                          title: 'Smart WhatsApp & Route Area Alarm',
                          subtitle:
                              'Auto-message on WhatsApp near pickup & alarm when reaching your selected area',
                        ),
                        const SizedBox(height: RsSpacing.sm),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(RsSpacing.lg),
                            child: Column(
                              children: [
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  value: _whatsappOptIn,
                                  title: const Text(
                                    'WhatsApp Pickup Alert',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    'Notify when bus approaches ${_stopName(_boardingStopId)}.',
                                  ),
                                  onChanged: (v) =>
                                      setState(() => _whatsappOptIn = v),
                                ),
                                if (_whatsappOptIn) ...[
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _whatsappPhoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      labelText:
                                          'WhatsApp Number (with country code)',
                                      hintText: '+9779800000000',
                                      prefixIcon: Icon(Icons.chat),
                                    ),
                                    validator: (v) => _whatsappOptIn
                                        ? RsValidators.phone(v)
                                        : null,
                                  ),
                                ],
                                const Divider(height: 24),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  value: _alarmEnabled,
                                  title: const Text(
                                    'Selected Route Area Alarm',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  subtitle: Text(
                                    'Wake-up alarm before ${_stopName(_alarmStopId)}.',
                                  ),
                                  onChanged: (v) =>
                                      setState(() => _alarmEnabled = v),
                                ),
                                if (_alarmEnabled) ...[
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue: _alarmStopId,
                                    decoration: const InputDecoration(
                                      labelText: 'Alarm Target Area on Route',
                                      prefixIcon: Icon(
                                          Icons.notifications_active_outlined),
                                    ),
                                    items: widget.trip.stops
                                        .skip(1)
                                        .map((s) => DropdownMenuItem(
                                              value: s.id,
                                              child: Text(
                                                  '${s.name} (${s.city})',
                                                  overflow:
                                                      TextOverflow.ellipsis),
                                            ))
                                        .toList(),
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _alarmStopId = v);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  DropdownButtonFormField<double>(
                                    initialValue: _alarmRadiusKm,
                                    decoration: const InputDecoration(
                                      labelText: 'Alert Distance Radius',
                                      prefixIcon: Icon(Icons.radar),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                          value: 1.0,
                                          child: Text('1 km before area')),
                                      DropdownMenuItem(
                                          value: 2.0,
                                          child: Text('2 km before area')),
                                      DropdownMenuItem(
                                          value: 5.0,
                                          child: Text('5 km before area')),
                                    ],
                                    onChanged: (v) {
                                      if (v != null) {
                                        setState(() => _alarmRadiusKm = v);
                                      }
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: RsSpacing.xl),

                        // 3. Passenger Details (Self auto-fetch OR Add Passenger Details)
                        const RsSectionHeader(
                          title: 'Passenger Details',
                          subtitle:
                              'Choose Myself to use your profile, or add passenger details',
                        ),
                        const SizedBox(height: RsSpacing.sm),
                        for (var i = 0;
                            i < widget.selectedSeats.length;
                            i++) ...[
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(RsSpacing.lg),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Seat ${widget.selectedSeats[i].seatCode} (${widget.selectedSeats[i].seatType.toUpperCase()})',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: RsColors.volcanic,
                                        ),
                                      ),
                                      if (hasProfile)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            _passengerModeChip(
                                              label: 'Myself',
                                              selected: _isSelfPassenger[i],
                                              onTap: () =>
                                                  _setSelfMode(i, true),
                                            ),
                                            const SizedBox(width: 6),
                                            _passengerModeChip(
                                              label: 'Other',
                                              selected: !_isSelfPassenger[i],
                                              onTap: () =>
                                                  _setSelfMode(i, false),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: RsSpacing.sm),
                                  if (_isSelfPassenger[i] && hasProfile)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF6EDE3),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: const Color(0xFFD9C3AE)),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(Icons.person_outline,
                                              size: 18,
                                              color: RsColors.volcanic),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  user!.fullName,
                                                  style: const TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w800,
                                                    color: RsColors.volcanic,
                                                  ),
                                                ),
                                                Text(
                                                  (user.phone?.isNotEmpty ?? false)
                                                      ? 'Fetched from your profile • ${user.phone}'
                                                      : 'Fetched from your profile',
                                                  style: const TextStyle(
                                                    fontSize: 11,
                                                    color: Color(0xFF5A493C),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                _setSelfMode(i, false),
                                            child: const Text('Change'),
                                          ),
                                        ],
                                      ),
                                    )
                                  else ...[
                                    TextFormField(
                                      controller: _nameCtrls[i],
                                      decoration: const InputDecoration(
                                          labelText: 'Full Name'),
                                      validator: (v) =>
                                          RsValidators.requiredField(v,
                                              label: 'Name'),
                                    ),
                                    const SizedBox(height: RsSpacing.sm),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextFormField(
                                            controller: _ageCtrls[i],
                                            keyboardType: TextInputType.number,
                                            decoration: const InputDecoration(
                                                labelText: 'Age'),
                                            validator: (v) =>
                                                RsValidators.positiveNumber(v,
                                                    label: 'Age'),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child:
                                              DropdownButtonFormField<String>(
                                            initialValue: _genders[i],
                                            decoration: const InputDecoration(
                                                labelText: 'Gender'),
                                            items: const [
                                              DropdownMenuItem(
                                                  value: 'female',
                                                  child: Text('Female')),
                                              DropdownMenuItem(
                                                  value: 'male',
                                                  child: Text('Male')),
                                              DropdownMenuItem(
                                                  value: 'other',
                                                  child: Text('Other')),
                                            ],
                                            onChanged: (v) {
                                              if (v != null) {
                                                setState(
                                                    () => _genders[i] = v);
                                              }
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: RsSpacing.md),
                        ],
                        const SizedBox(height: RsSpacing.md),

                        // 4. Payment Method & Summary
                        const RsSectionHeader(
                            title: 'Payment Method & Summary'),
                        const SizedBox(height: RsSpacing.sm),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(RsSpacing.lg),
                            child: Column(
                              children: [
                                DropdownButtonFormField<String>(
                                  initialValue: _paymentProvider,
                                  decoration: const InputDecoration(
                                      labelText: 'Payment Provider'),
                                  items: const [
                                    DropdownMenuItem(
                                        value: 'esewa',
                                        child: Text('eSewa Wallet (NPR)')),
                                    DropdownMenuItem(
                                        value: 'khalti',
                                        child: Text('Khalti Wallet (NPR)')),
                                    DropdownMenuItem(
                                        value: 'card_gateway',
                                        child: Text('ConnectIPS / Card')),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) {
                                      setState(() => _paymentProvider = v);
                                    }
                                  },
                                ),
                                const Divider(height: 24),
                                _FareRow(
                                  'Seats (${widget.selectedSeats.length})',
                                  RsFormatters.currency(seatTotal,
                                      currencyCode: widget.trip.currency),
                                ),
                                _FareRow(
                                  'Platform Fee (5%)',
                                  RsFormatters.currency(serviceFee,
                                      currencyCode: widget.trip.currency),
                                ),
                                _FareRow(
                                  'Taxes (8%)',
                                  RsFormatters.currency(tax,
                                      currencyCode: widget.trip.currency),
                                ),
                                const Divider(height: 18),
                                _FareRow(
                                  'Total Due',
                                  RsFormatters.currency(grandTotal,
                                      currencyCode: widget.trip.currency),
                                  bold: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: RsSpacing.xl),
                        RsPrimaryButton(
                          label:
                              'Pay ${RsFormatters.currency(grandTotal, currencyCode: widget.trip.currency)}',
                          icon: Icons.lock,
                          isLoading: _submitting,
                          onPressed: _submitAndPay,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _passengerModeChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? RsColors.volcanic : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? RsColors.volcanic : RsColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : RsColors.inkMuted,
          ),
        ),
      ),
    );
  }
}

class _FareRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _FareRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 16 : 13,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? RsColors.ink : RsColors.inkMuted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Text(label, style: style), Text(value, style: style)],
      ),
    );
  }
}
