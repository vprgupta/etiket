import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../search/results_screen.dart';
import '../search/widgets/explore_coach_card.dart';
import '../seat_selection/seat_selection_screen.dart';
import '../trip_detail/bus_detail_screen.dart';
import 'widgets/coach_onboarding_lane.dart';

class HomeScreen extends StatefulWidget {
  final AppDependencies deps;
  const HomeScreen({super.key, required this.deps});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String? _coachClass;
  int _passengerCount = 1;
  double _swapTurns = 0.0;

  List<TripSummary> _featuredTrips = [];
  List<String> _cities = [];
  bool _loading = true;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    widget.deps.demoMode.addListener(_onDemoModeChanged);
    _loadInitial();
  }

  @override
  void dispose() {
    widget.deps.demoMode.removeListener(_onDemoModeChanged);
    _originCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  void _onDemoModeChanged() {
    if (mounted) _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        widget.deps.api.searchTrips(),
        widget.deps.api.getSupportedCities(),
      ]);
      if (!mounted) return;
      setState(() {
        _featuredTrips = results[0] as List<TripSummary>;
        _cities = results[1] as List<String>;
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

  void _swapCities() {
    final temp = _originCtrl.text;
    setState(() {
      _originCtrl.text = _destCtrl.text;
      _destCtrl.text = temp;
      _swapTurns += 0.5;
    });
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _openSearchResults() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          deps: widget.deps,
          origin: _originCtrl.text.trim(),
          destination: _destCtrl.text.trim(),
          date:
              '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
          coachClass: _coachClass,
          passengerCount: _passengerCount,
        ),
      ),
    );
  }

  Future<void> _openDirectSeatSelection(TripSummary summary) async {
    try {
      final detail = await widget.deps.api.getTripDetail(summary.id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SeatSelectionScreen(
            deps: widget.deps,
            trip: detail,
            targetPassengerCount: _passengerCount,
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
    final today = DateTime.now();
    final tomorrow = today.add(const Duration(days: 1));

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: EdgeInsets.fromLTRB(
                  RsSpacing.lg,
                  MediaQuery.of(context).padding.top + RsSpacing.md,
                  RsSpacing.lg,
                  RsSpacing.md,
                ),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE8C5A2), Color(0xFFF5E9DC)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(30),
                  ),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE6DDD4)),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.86),
                                borderRadius:
                                    BorderRadius.circular(RsRadii.pill),
                                border: Border.all(
                                    color: const Color(0xFFC7A688)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 6,
                                    height: 6,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: RsColors.signalOrange,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'ETIKET • TRAVEL ALL NEPAL',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: RsColors.volcanic,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.0,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: widget.deps.demoMode.enabled
                              ? RsColors.signalOrange
                              : RsColors.volcanic,
                          side: BorderSide(
                            color: widget.deps.demoMode.enabled
                                ? RsColors.signalOrange
                                : RsColors.volcanic,
                          ),
                          label: Text(
                            widget.deps.demoMode.enabled
                                ? 'Demo Active'
                                : 'Try Demo',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onPressed: () {
                            if (widget.deps.demoMode.enabled) {
                              widget.deps.disableDemoMode();
                            } else {
                              widget.deps.enableDemoMode();
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    AnimatedBuilder(
                      animation: Listenable.merge([_originCtrl, _destCtrl]),
                      builder: (_, __) => CoachOnboardingLane(
                        fromCity: _originCtrl.text,
                        toCity: _destCtrl.text,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Search your journey',
                      style: TextStyle(
                        color: RsColors.volcanic,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: RsSpacing.sm + 4),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFCF8),
                        borderRadius: BorderRadius.circular(RsRadii.lg),
                        border: Border.all(color: const Color(0xFFE6DDD4)),
                        boxShadow: [
                          BoxShadow(
                            color: RsColors.volcanic.withValues(alpha: 0.06),
                            blurRadius: 16,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Theme(
                        data: Theme.of(context).copyWith(
                          inputDecorationTheme:
                              Theme.of(context).inputDecorationTheme.copyWith(
                                    fillColor: Colors.white,
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius:
                                          BorderRadius.circular(RsRadii.md),
                                      borderSide: const BorderSide(
                                          color: Color(0xFFE6DDD4)),
                                    ),
                                  ),
                        ),
                        child: Padding(
                        padding: const EdgeInsets.all(RsSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Stack(
                              alignment: Alignment.center,
                              children: [
                                Column(
                                  children: [
                                    Autocomplete<String>(
                                      optionsBuilder: (val) => _cities.where(
                                          (c) => c.toLowerCase().contains(
                                              val.text.toLowerCase())),
                                      onSelected: (v) => _originCtrl.text = v,
                                      fieldViewBuilder:
                                          (_, ctrl, focus, onSubmit) {
                                        if (ctrl.text != _originCtrl.text) {
                                          ctrl.text = _originCtrl.text;
                                        }
                                        ctrl.addListener(
                                            () => _originCtrl.text = ctrl.text);
                                        return TextField(
                                          controller: ctrl,
                                          focusNode: focus,
                                          decoration: const InputDecoration(
                                            labelText: 'From',
                                            hintText: 'e.g. Kathmandu',
                                            prefixIcon: Icon(Icons.trip_origin,
                                                size: 18),
                                            contentPadding: EdgeInsets.fromLTRB(
                                                12, 12, 52, 12),
                                            isDense: true,
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 10),
                                    Autocomplete<String>(
                                      optionsBuilder: (val) => _cities.where(
                                          (c) => c.toLowerCase().contains(
                                              val.text.toLowerCase())),
                                      onSelected: (v) => _destCtrl.text = v,
                                      fieldViewBuilder:
                                          (_, ctrl, focus, onSubmit) {
                                        if (ctrl.text != _destCtrl.text) {
                                          ctrl.text = _destCtrl.text;
                                        }
                                        ctrl.addListener(
                                            () => _destCtrl.text = ctrl.text);
                                        return TextField(
                                          controller: ctrl,
                                          focusNode: focus,
                                          decoration: const InputDecoration(
                                            labelText: 'To',
                                            hintText: 'e.g. Pokhara',
                                            prefixIcon: Icon(Icons.location_on,
                                                size: 18),
                                            contentPadding: EdgeInsets.fromLTRB(
                                                12, 12, 52, 12),
                                            isDense: true,
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                                Positioned(
                                  right: 12,
                                  child: Material(
                                    color: const Color(0xFFE4F3F0),
                                    shape: const CircleBorder(
                                      side: BorderSide(
                                          color: Color(0xFFA9D8D5), width: 1.5),
                                    ),
                                    elevation: 1,
                                    child: InkWell(
                                      customBorder: const CircleBorder(),
                                      onTap: _swapCities,
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: AnimatedRotation(
                                          turns: _swapTurns,
                                          duration:
                                              const Duration(milliseconds: 240),
                                          child: const Icon(
                                            Icons.swap_vert,
                                            size: 20,
                                            color: RsColors.volcanic,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                ChoiceChip(
                                  label: const Text('Today'),
                                  selected: _isSameDay(_selectedDate, today),
                                  onSelected: (_) =>
                                      setState(() => _selectedDate = today),
                                ),
                                ChoiceChip(
                                  label: const Text('Tomorrow'),
                                  selected:
                                      _isSameDay(_selectedDate, tomorrow),
                                  onSelected: (_) =>
                                      setState(() => _selectedDate = tomorrow),
                                ),
                                ActionChip(
                                  avatar: const Icon(Icons.calendar_today,
                                      size: 14),
                                  label: Text(
                                      RsFormatters.dateShort(_selectedDate)),
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _selectedDate,
                                      firstDate: DateTime.now()
                                          .subtract(const Duration(days: 1)),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 90)),
                                    );
                                    if (picked != null) {
                                      setState(() => _selectedDate = picked);
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: DropdownButtonFormField<String?>(
                                    initialValue: _coachClass,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Vehicle Class',
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                    ),
                                    items: const [
                                      DropdownMenuItem(
                                          value: null,
                                          child: Text('All Classes',
                                              overflow: TextOverflow.ellipsis)),
                                      DropdownMenuItem(
                                          value: 'executive',
                                          child: Text('Tourist Sofa',
                                              overflow: TextOverflow.ellipsis)),
                                      DropdownMenuItem(
                                          value: 'sleeper',
                                          child: Text('Sleeper',
                                              overflow: TextOverflow.ellipsis)),
                                      DropdownMenuItem(
                                          value: 'luxury',
                                          child: Text('VIP Luxury',
                                              overflow: TextOverflow.ellipsis)),
                                    ],
                                    onChanged: (v) =>
                                        setState(() => _coachClass = v),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 4,
                                  child: Container(
                                    height: 44,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.92),
                                      borderRadius:
                                          BorderRadius.circular(RsRadii.md),
                                      border: Border.all(
                                          color: const Color(0xFFC0DADD)),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: _passengerCount > 1
                                              ? () => setState(
                                                  () => _passengerCount--)
                                              : null,
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.remove,
                                              size: 16,
                                              color: _passengerCount > 1
                                                  ? RsColors.ink
                                                  : RsColors.inkSubtle,
                                            ),
                                          ),
                                        ),
                                        Flexible(
                                          child: Text(
                                            '$_passengerCount Pax',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13),
                                          ),
                                        ),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: _passengerCount < 6
                                              ? () => setState(
                                                  () => _passengerCount++)
                                              : null,
                                          child: Padding(
                                            padding: const EdgeInsets.all(6),
                                            child: Icon(
                                              Icons.add,
                                              size: 16,
                                              color: _passengerCount < 6
                                                  ? RsColors.ink
                                                  : RsColors.inkSubtle,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: RsSpacing.md),
                            RsPrimaryButton(
                              label: 'Explore journeys',
                              icon: Icons.search,
                              onPressed: _openSearchResults,
                            ),
                          ],
                        ),
                      ),
                    ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(RsSpacing.lg),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  RsSectionHeader(
                    title: widget.deps.demoMode.enabled
                        ? 'Demo Scheduled Departures'
                        : 'Upcoming Scheduled Departures',
                    subtitle: widget.deps.demoMode.enabled
                        ? 'Simulated routes & NPR fares for offline preview'
                        : 'Live seat availability & verified coach operators',
                  ),
                  const SizedBox(height: RsSpacing.md),
                  if (_error != null)
                    RsErrorState(
                      isOffline: _error!.isOfflineOrNetwork,
                      message: _error!.friendlyMessage,
                      onRetry: _loadInitial,
                      secondaryAction: RsSecondaryButton(
                        label: 'Launch Interactive Demo',
                        icon: Icons.science_outlined,
                        onPressed: widget.deps.enableDemoMode,
                      ),
                    )
                  else if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_featuredTrips.isEmpty)
                    RsEmptyState(
                      icon: Icons.directions_bus_outlined,
                      title: 'No departures scheduled yet',
                      message:
                          'Try switching dates or explore our offline interactive demo to preview the booking flow.',
                      action: RsPrimaryButton(
                        label: 'Refresh Departures',
                        onPressed: _loadInitial,
                      ),
                      secondaryAction: RsSecondaryButton(
                        label: 'Launch Interactive Demo',
                        onPressed: widget.deps.enableDemoMode,
                      ),
                    )
                  else
                    for (final trip in _featuredTrips) ...[
                      ExploreCoachCard(
                        trip: trip,
                        onBusInfo: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => BusDetailScreen(
                              deps: widget.deps,
                              tripId: trip.id,
                              passengerCount: _passengerCount,
                            ),
                          ),
                        ),
                        onSelectSeats: () => _openDirectSeatSelection(trip),
                      ),
                      const SizedBox(height: RsSpacing.md),
                    ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
