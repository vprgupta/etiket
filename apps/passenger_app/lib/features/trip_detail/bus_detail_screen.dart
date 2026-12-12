import 'package:flutter/material.dart';
import 'package:shared_api/shared_api.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../../core/app_dependencies.dart';
import '../../design_system/passenger_design_system.dart';
import '../seat_selection/seat_selection_screen.dart';

class BusDetailScreen extends StatefulWidget {
  final AppDependencies deps;
  final String tripId;
  final int passengerCount;

  const BusDetailScreen({
    super.key,
    required this.deps,
    required this.tripId,
    this.passengerCount = 1,
  });

  @override
  State<BusDetailScreen> createState() => _BusDetailScreenState();
}

class _BusDetailScreenState extends State<BusDetailScreen> {
  TripDetail? _detail;
  List<ReviewItem> _reviews = [];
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
      final results = await Future.wait([
        widget.deps.api.getTripDetail(widget.tripId),
        widget.deps.api.getTripReviews(widget.tripId),
      ]);
      if (!mounted) return;
      setState(() {
        _detail = results[0] as TripDetail;
        _reviews = results[1] as List<ReviewItem>;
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

  @override
  Widget build(BuildContext context) {
    final d = _detail;
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF8F1E9),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: RsColors.volcanic,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(d?.operatorName ?? 'Coach Details'),
      ),
      bottomNavigationBar: d == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.all(RsSpacing.lg),
                decoration: const BoxDecoration(
                  color: RsColors.surface,
                  border: Border(top: BorderSide(color: RsColors.border)),
                ),
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Starting from',
                          style:
                              TextStyle(fontSize: 12, color: RsColors.inkMuted),
                        ),
                        Text(
                          RsFormatters.currency(d.baseFare,
                              currencyCode: d.currency),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: RsColors.volcanic,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: RsSpacing.lg),
                    Expanded(
                      child: RsPrimaryButton(
                        label: 'Select Seats (${d.availableSeatsCount} left)',
                        icon: Icons.event_seat,
                        onPressed: d.availableSeatsCount > 0
                            ? () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => SeatSelectionScreen(
                                      deps: widget.deps,
                                      trip: d,
                                      targetPassengerCount:
                                          widget.passengerCount,
                                    ),
                                  ),
                                )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: RsGradientBackground(
        child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Padding(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  child: RsErrorState(
                    isOffline: _error!.isOfflineOrNetwork,
                    message: _error!.friendlyMessage,
                    onRetry: _load,
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(RsSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const RsSectionHeader(
                        title: 'Coach & Interior Gallery',
                        subtitle: 'Tap any photo to inspect cabin & legroom',
                      ),
                      const SizedBox(height: RsSpacing.md),
                      RsPhotoGallery(
                        photos: d!.photos,
                        photosVerified: d.photosVerified,
                        hasSamplePhotos: d.hasSamplePhotos,
                      ),
                      const SizedBox(height: RsSpacing.xl),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(RsSpacing.lg),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${d.originCity} → ${d.destinationCity}',
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  RsStatusBadge(status: d.coachClass),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${d.vehicleModel} • ${RsFormatters.dateTimeShort(d.departureTime)} (${RsFormatters.durationMinutes(d.durationMinutes)})',
                                style: const TextStyle(
                                    color: RsColors.inkMuted, fontSize: 13),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  const Icon(Icons.policy_outlined,
                                      size: 15, color: RsColors.inkMuted),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      d.cancellationPolicy,
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          color: RsColors.inkMuted,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 24),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: d.amenities
                                    .map((a) => Chip(
                                          avatar: const Icon(
                                              Icons.check_circle_outline,
                                              size: 16,
                                              color: RsColors.success),
                                          label: Text(a.label),
                                        ))
                                    .toList(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: RsSpacing.xl),
                      const RsSectionHeader(
                        title: 'Boarding & Drop-off Timeline',
                        subtitle: 'Scheduled stops along this route',
                      ),
                      const SizedBox(height: RsSpacing.md),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(RsSpacing.lg),
                          child: Column(
                            children: [
                              for (var i = 0; i < d.stops.length; i++) ...[
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      i == 0
                                          ? Icons.trip_origin
                                          : i == d.stops.length - 1
                                              ? Icons.location_on
                                              : Icons.circle,
                                      size: i == 0 || i == d.stops.length - 1
                                          ? 18
                                          : 10,
                                      color: i == d.stops.length - 1
                                          ? RsColors.success
                                          : RsColors.volcanic,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${d.stops[i].name} (${d.stops[i].city})',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700),
                                          ),
                                          if (d.stops[i].address != null)
                                            Text(
                                              d.stops[i].address!,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  color: RsColors.inkMuted),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      RsFormatters.timeHm(
                                        d.departureTime.add(Duration(
                                            minutes:
                                                d.stops[i].offsetMinutes)),
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: RsColors.ink,
                                      ),
                                    ),
                                  ],
                                ),
                                if (i < d.stops.length - 1)
                                  const Divider(height: 20),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: RsSpacing.xl),
                      RsSectionHeader(
                        title: 'Passenger Reviews (${_reviews.length})',
                      ),
                      const SizedBox(height: RsSpacing.md),
                      if (_reviews.isEmpty)
                        const Text(
                          'No verified passenger reviews yet for this departure.',
                          style: TextStyle(color: RsColors.inkMuted),
                        )
                      else
                        for (final r in _reviews) ...[
                          Card(
                            child: ListTile(
                              title: Row(
                                children: [
                                  Text(r.authorName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700)),
                                  const Spacer(),
                                  const Icon(Icons.star,
                                      size: 16, color: RsColors.warning),
                                  Text(' ${r.rating}/5'),
                                ],
                              ),
                              subtitle: r.comment != null
                                  ? Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(r.comment!),
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),
                ),
      ),
    );
  }
}
