import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../seat_selection/seat_selection_screen.dart';
import '../trip_detail/bus_detail_screen.dart';
import 'widgets/explore_coach_card.dart';

class ResultsScreen extends StatefulWidget {
  final AppDependencies deps;
  final String origin;
  final String destination;
  final String? date;
  final String? coachClass;
  final int passengerCount;

  const ResultsScreen({
    super.key,
    required this.deps,
    required this.origin,
    required this.destination,
    this.date,
    this.coachClass,
    this.passengerCount = 1,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  List<TripSummary> _trips = [];
  bool _loading = true;
  ApiException? _error;
  String _sortBy = 'departure';
  late String? _activeDate;
  late String? _activeClass;

  static const _classFilters = <({String? value, String label})>[
    (value: null, label: 'All Coaches'),
    (value: 'VIP Sofa', label: 'VIP 2+1 Sofa'),
    (value: 'Deluxe A/C', label: 'Deluxe A/C'),
    (value: 'Sleeper', label: 'Night Sleeper'),
  ];

  static const _sortOptions = <({String key, String label})>[
    (key: 'departure', label: 'Earliest'),
    (key: 'price', label: 'Cheapest'),
    (key: 'rating', label: 'Top Rated'),
  ];

  @override
  void initState() {
    super.initState();
    _activeDate = widget.date;
    _activeClass = widget.coachClass;
    _fetch();
  }

  String _formatDateIso(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  String _shortMonthDay(DateTime dt) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  String _dayLabel(DateTime dt, int offset) {
    if (offset == 0) return 'Today';
    if (offset == 1) return 'Tomorrow';
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return weekdays[dt.weekday - 1];
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.deps.api.searchTrips(
        origin: widget.origin,
        destination: widget.destination,
        date: _activeDate,
        coachClass: _activeClass,
      );
      final filtered = list
          .where((t) => t.availableSeatsCount >= widget.passengerCount)
          .toList();
      _sortList(filtered);
      if (!mounted) return;
      setState(() {
        _trips = filtered;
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

  void _sortList(List<TripSummary> list) {
    if (_sortBy == 'price') {
      list.sort((a, b) => a.baseFare.compareTo(b.baseFare));
    } else if (_sortBy == 'rating') {
      list.sort(
          (a, b) => (b.operatorRating ?? 0).compareTo(a.operatorRating ?? 0));
    } else {
      list.sort((a, b) => a.departureTime.compareTo(b.departureTime));
    }
  }

  Future<void> _openSeats(TripSummary trip) async {
    try {
      final detail = await widget.deps.api.getTripDetail(trip.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SeatSelectionScreen(
            deps: widget.deps,
            trip: detail,
            targetPassengerCount: widget.passengerCount,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.friendlyMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final originLabel = widget.origin.isEmpty ? 'Any City' : widget.origin;
    final destLabel =
        widget.destination.isEmpty ? 'All Routes' : widget.destination;
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F1E9),
      body: Column(
        children: [
          // WARM SANDSTONE HEADER
          Container(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.of(context).padding.top + 10,
              16,
              14,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE8C5A2), Color(0xFFF5E9DC)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
              border: Border(bottom: BorderSide(color: Color(0xFFE6DDD4))),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Material(
                      color: Colors.white.withValues(alpha: 0.85),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: const Color(0xFFE6DDD4)),
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: RsColors.volcanic,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  originLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: RsColors.volcanic,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 6),
                                child: Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 16,
                                  color: RsColors.signalOrange,
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  destLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: RsColors.volcanic,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.passengerCount} Passenger${widget.passengerCount == 1 ? '' : 's'} • Explore Coaches',
                            style: const TextStyle(
                              color: Color(0xFF5A493C),
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _activeDate = null;
                          _activeClass = null;
                        });
                        _fetch();
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: RsColors.volcanic,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          _activeDate == null ? 'All Dates' : 'Reset',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 5-Day Interactive Date Strip
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: 5,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, idx) {
                      final dt = today.add(Duration(days: idx));
                      final iso = _formatDateIso(dt);
                      final isSelected = _activeDate == iso;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _activeDate = isSelected ? null : iso;
                          });
                          _fetch();
                        },
                        child: Container(
                          width: 72,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? RsColors.volcanic
                                : Colors.white.withValues(alpha: 0.78),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? RsColors.volcanic
                                  : const Color(0xFFE6DDD4)
                                      .withValues(alpha: 0.75),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _dayLabel(dt, idx),
                                style: TextStyle(
                                  color: isSelected
                                      ? const Color(0xFFF5E9DC)
                                      : const Color(0xFF5A493C),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _shortMonthDay(dt),
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : RsColors.volcanic,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),

          // FILTER & SORT BAR
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              children: [
                SizedBox(
                  height: 32,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _classFilters.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, idx) {
                      final item = _classFilters[idx];
                      final selected = _activeClass == item.value;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _activeClass = item.value);
                          _fetch();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: selected ? RsColors.volcanic : Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected
                                  ? RsColors.volcanic
                                  : const Color(0xFFE6DDD4),
                            ),
                          ),
                          child: Text(
                            item.label,
                            style: TextStyle(
                              color: selected ? Colors.white : RsColors.volcanic,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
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
                      child: Text(
                        '${_trips.length} Coach${_trips.length == 1 ? '' : 'es'} Available',
                        style: const TextStyle(
                          color: RsColors.volcanic,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE6DDD4)),
                      ),
                      child: Row(
                        children: _sortOptions.map((opt) {
                          final active = _sortBy == opt.key;
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _sortBy = opt.key;
                                _sortList(_trips);
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: active
                                    ? const Color(0xFFFF896F)
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Text(
                                opt.label,
                                style: TextStyle(
                                  color: active
                                      ? Colors.white
                                      : const Color(0xFF5C6F73),
                                  fontSize: 10,
                                  fontWeight: active
                                      ? FontWeight.w800
                                      : FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // RESULTS BODY
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Padding(
                        padding: const EdgeInsets.all(RsSpacing.lg),
                        child: RsErrorState(
                          isOffline: _error!.isOfflineOrNetwork,
                          message: _error!.friendlyMessage,
                          onRetry: _fetch,
                        ),
                      )
                    : _trips.isEmpty
                        ? RsEmptyState(
                            icon: Icons.search_off,
                            title: 'No matching coaches found',
                            message:
                                'No scheduled departures match all active filters for ${widget.passengerCount} passenger(s).',
                            action: RsPrimaryButton(
                              label: 'Show All Dates & Classes',
                              onPressed: () {
                                setState(() {
                                  _activeDate = null;
                                  _activeClass = null;
                                });
                                _fetch();
                              },
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _fetch,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                              itemCount: _trips.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, idx) {
                                final trip = _trips[idx];
                                return ExploreCoachCard(
                                  trip: trip,
                                  onBusInfo: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => BusDetailScreen(
                                        deps: widget.deps,
                                        tripId: trip.id,
                                        passengerCount: widget.passengerCount,
                                      ),
                                    ),
                                  ),
                                  onSelectSeats: () => _openSeats(trip),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
