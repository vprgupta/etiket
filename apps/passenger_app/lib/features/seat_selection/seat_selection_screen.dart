import 'dart:async';
import 'dart:developer' as dev;
import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../auth/auth_screen.dart';
import '../checkout/passenger_stops_checkout_screen.dart';

enum _SeatFilter { all, window, vip, pairs }

class SeatSelectionScreen extends StatefulWidget {
  final AppDependencies deps;
  final TripDetail trip;
  final int targetPassengerCount;

  const SeatSelectionScreen({
    super.key,
    required this.deps,
    required this.trip,
    this.targetPassengerCount = 1,
  });

  @override
  State<SeatSelectionScreen> createState() => _SeatSelectionScreenState();
}

class _SeatSelectionScreenState extends State<SeatSelectionScreen> {
  TripSeatMapResponse? _seatMap;
  final Set<String> _selectedSeats = {};
  TripSeat? _inspectedSeat;
  _SeatFilter _activeFilter = _SeatFilter.all;
  StreamSubscription<Map<String, dynamic>>? _wsSub;
  bool _loading = true;
  bool _holding = false;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _loadSeats();
    _subscribeLiveUpdates();
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    super.dispose();
  }

  Future<void> _loadSeats() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final map = await widget.deps.api.getTripSeats(widget.trip.id);
      if (!mounted) return;
      TripSeat? firstAvailable;
      for (final s in map.seats) {
        if (s.status == SeatStatus.available &&
            s.seatType != 'aisle' &&
            s.seatType != 'empty') {
          firstAvailable = s;
          break;
        }
      }
      setState(() {
        _seatMap = map;
        _inspectedSeat ??= firstAvailable;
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

  void _subscribeLiveUpdates() {
    try {
      final stream = widget.deps.demoMode.enabled
          ? widget.deps.demoApi.seatUpdatesFor(widget.trip.id)
          : widget.deps.wsClient.connectTripSeats(widget.trip.id);
      _wsSub = stream.listen(
        (event) {
          final codes =
              (event['seat_codes'] as List<dynamic>? ?? []).cast<String>();
          final newStatusStr = event['status'] as String?;
          if (codes.isEmpty || newStatusStr == null || _seatMap == null) {
            return;
          }
          final newStatus = SeatStatus.fromString(newStatusStr);
          setState(() {
            final updated = _seatMap!.seats.map((s) {
              if (codes.contains(s.seatCode)) {
                if (newStatus != SeatStatus.available) {
                  _selectedSeats.remove(s.seatCode);
                }
                return s.copyWith(status: newStatus);
              }
              return s;
            }).toList();
            _seatMap = TripSeatMapResponse(
              tripId: _seatMap!.tripId,
              totalDecks: _seatMap!.totalDecks,
              rows: _seatMap!.rows,
              columns: _seatMap!.columns,
              currency: _seatMap!.currency,
              seats: updated,
            );
          });
        },
        onError: (err, st) {
          dev.log('Seat stream error',
              name: 'RideSeatSeats', error: err, stackTrace: st);
        },
      );
    } catch (err, st) {
      dev.log('Seat socket connect failed',
          name: 'RideSeatSeats', error: err, stackTrace: st);
    }
  }

  void _toggleSeat(TripSeat seat) {
    setState(() {
      _inspectedSeat = seat;
      if (_selectedSeats.contains(seat.seatCode)) {
        _selectedSeats.remove(seat.seatCode);
      } else {
        if (_selectedSeats.length >= 6) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You can hold up to 6 seats at once.')),
          );
          return;
        }
        _selectedSeats.add(seat.seatCode);
      }
    });
  }

  bool _isWindowSeat(TripSeat seat) {
    final cols = _seatMap?.columns ?? 5;
    return seat.colIdx == 0 || seat.colIdx == cols - 1;
  }

  TripSeat? _adjacentPartner(TripSeat seat) {
    if (_seatMap == null) return null;
    for (final candidate in _seatMap!.seats) {
      if (candidate.deck == seat.deck &&
          candidate.rowIdx == seat.rowIdx &&
          (candidate.colIdx - seat.colIdx).abs() == 1 &&
          candidate.seatType != 'aisle' &&
          candidate.seatType != 'empty') {
        return candidate;
      }
    }
    return null;
  }

  Set<String>? get _highlightedCodes {
    if (_seatMap == null || _activeFilter == _SeatFilter.all) return null;
    final matching = <String>{};
    for (final s in _seatMap!.seats) {
      if (s.seatType == 'aisle' || s.seatType == 'empty') continue;
      switch (_activeFilter) {
        case _SeatFilter.all:
          break;
        case _SeatFilter.window:
          if (_isWindowSeat(s)) matching.add(s.seatCode);
          break;
        case _SeatFilter.vip:
          if (s.seatType == 'vip' || s.seatType == 'recliner') {
            matching.add(s.seatCode);
          }
          break;
        case _SeatFilter.pairs:
          final partner = _adjacentPartner(s);
          if (s.status == SeatStatus.available &&
              partner != null &&
              partner.status == SeatStatus.available) {
            matching.add(s.seatCode);
          }
          break;
      }
    }
    return matching;
  }

  double get _selectedSubtotal {
    if (_seatMap == null) return 0;
    return _seatMap!.seats
        .where((s) => _selectedSeats.contains(s.seatCode))
        .fold(0.0, (sum, s) => sum + s.fare);
  }

  Future<void> _acquireHoldAndContinue() async {
    if (!widget.deps.sessionController.isAuthenticated) {
      final loggedIn = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => AuthScreen(
            deps: widget.deps,
            onAuthenticated: () => Navigator.of(context).pop(true),
          ),
        ),
      );
      if (loggedIn != true) return;
    }

    setState(() {
      _holding = true;
      _error = null;
    });
    try {
      final seatList = _selectedSeats.toList()..sort();
      final hold = await widget.deps.api.acquireSeatHold(
        tripId: widget.trip.id,
        seatCodes: seatList,
      );
      if (!mounted) return;
      final selectedSeatObjects = _seatMap!.seats
          .where((s) => _selectedSeats.contains(s.seatCode))
          .toList();
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PassengerStopsCheckoutScreen(
            deps: widget.deps,
            trip: widget.trip,
            hold: hold,
            selectedSeats: selectedSeatObjects,
          ),
        ),
      );
      _selectedSeats.clear();
      await _loadSeats();
    } on ApiException catch (e) {
      setState(() => _error = e);
      await _loadSeats();
    } finally {
      if (mounted) setState(() => _holding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final inspected = _inspectedSeat;
    final partner = inspected != null ? _adjacentPartner(inspected) : null;
    final canAddPartner = partner != null &&
        partner.status == SeatStatus.available &&
        !_selectedSeats.contains(partner.seatCode) &&
        _selectedSeats.length < 6;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: const Color(0xFFE8C5A2),
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: RsColors.volcanic),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Select Your Seat',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: RsColors.volcanic,
              ),
            ),
            Text(
              '${widget.trip.originCity} → ${widget.trip.destinationCity} • ${widget.trip.vehicleModel}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF5A493C),
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE6DDD4)),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(radius: 3.5, backgroundColor: RsColors.success),
                SizedBox(width: 5),
                Text(
                  'Live',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: RsColors.volcanic,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loadSeats,
            icon: const Icon(Icons.refresh, color: RsColors.volcanic),
            tooltip: 'Sync live inventory',
          ),
        ],
      ),
      bottomNavigationBar: _selectedSeats.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: BoxDecoration(
                  color: RsColors.surface,
                  border: const Border(top: BorderSide(color: RsColors.border)),
                  boxShadow: [
                    BoxShadow(
                      color: RsColors.volcanic.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 30,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _selectedSeats.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, idx) {
                          final sorted = _selectedSeats.toList()..sort();
                          final code = sorted[idx];
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedSeats.remove(code)),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF1EC),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: RsColors.signalOrange
                                      .withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    code,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: RsColors.volcanic,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Text(
                                    '×',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: RsColors.signalOrange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Fare • 10m hold',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.5,
                                  color: RsColors.inkMuted,
                                ),
                              ),
                              Text(
                                RsFormatters.currency(_selectedSubtotal,
                                    currencyCode: widget.trip.currency),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: RsColors.volcanic,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: RsSpacing.md),
                        SizedBox(
                          width: 176,
                          child: RsPrimaryButton(
                            label: 'Lock & Continue →',
                            isLoading: _holding,
                            onPressed: _acquireHoldAndContinue,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Warm Sandstone Inspector Header Strip
                if (inspected != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFFE8C5A2), Color(0xFFF5E9DC), Color(0xFFF8F1E9)],
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.94),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white),
                        boxShadow: [
                          BoxShadow(
                            color: RsColors.volcanic.withValues(alpha: 0.06),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: _selectedSeats.contains(inspected.seatCode)
                                  ? RsColors.signalOrange
                                  : RsColors.volcanic,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  inspected.seatCode,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _isWindowSeat(inspected) ? 'WIN' : 'AIS',
                                  style: const TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white70,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Seat ${inspected.seatCode} • ${_seatTypeLabel(inspected.seatType)}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: RsColors.volcanic,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${_cabinZoneLabel(inspected.rowIdx)} • ${_isWindowSeat(inspected) ? 'Window' : 'Aisle'}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF54686B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                RsFormatters.currency(inspected.fare,
                                    currencyCode: widget.trip.currency),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: RsColors.signalOrange,
                                ),
                              ),
                              if (canAddPartner) ...[
                                const SizedBox(height: 3),
                                GestureDetector(
                                  onTap: () => _toggleSeat(partner),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF1EC),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: RsColors.signalOrange
                                            .withValues(alpha: 0.45),
                                      ),
                                    ),
                                    child: Text(
                                      '+ Pair ${partner.seatCode}',
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFFD94E24),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                // One-Tap Filter Strip
                Container(
                  color: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _filterPill('All Seats', _SeatFilter.all),
                        const SizedBox(width: 6),
                        _filterPill('Window', _SeatFilter.window),
                        const SizedBox(width: 6),
                        _filterPill('VIP Sofa', _SeatFilter.vip),
                        const SizedBox(width: 6),
                        _filterPill('Pairs Together', _SeatFilter.pairs),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 1, color: RsColors.border),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(RsSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          RsErrorBanner(
                            isOffline: _error!.isOfflineOrNetwork,
                            message: _error!.friendlyMessage,
                            onRetry: _loadSeats,
                          ),
                          const SizedBox(height: RsSpacing.md),
                        ],
                        if (widget.targetPassengerCount > 1 &&
                            _selectedSeats.length <
                                widget.targetPassengerCount) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            margin: const EdgeInsets.only(bottom: RsSpacing.md),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF6EDE3),
                              borderRadius: BorderRadius.circular(RsRadii.md),
                              border: Border.all(color: const Color(0xFFD9C3AE)),
                            ),
                            child: Text(
                              'Select ${widget.targetPassengerCount} seats for your group (${_selectedSeats.length}/${widget.targetPassengerCount} chosen).',
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: RsColors.volcanic),
                            ),
                          ),
                        ],
                        if (_seatMap != null)
                          RsSeatMap(
                            seatMap: _seatMap!,
                            selectedSeatCodes: _selectedSeats,
                            highlightedSeatCodes: _highlightedCodes,
                            onSeatTap: _toggleSeat,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _filterPill(String label, _SeatFilter filter) {
    final active = _activeFilter == filter;
    return GestureDetector(
      onTap: () => setState(() => _activeFilter = filter),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? RsColors.volcanic : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? RsColors.volcanic : const Color(0xFFE6DDD4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w800 : FontWeight.w700,
            color: active ? Colors.white : RsColors.volcanic,
          ),
        ),
      ),
    );
  }

  String _seatTypeLabel(String raw) {
    switch (raw) {
      case 'vip':
      case 'recliner':
        return 'VIP Sofa';
      case 'sleeper':
        return 'Sleeper';
      default:
        return 'Tourist Sofa';
    }
  }

  String _cabinZoneLabel(int rowIdx) {
    if (rowIdx <= 1) return 'Front Cabin • Extra Legroom';
    if (rowIdx <= 3) return 'Mid Cabin • Smooth Ride';
    return 'Rear Cabin';
  }
}
