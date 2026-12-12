import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_ui/shared_ui.dart';
import 'package:shared_utils/shared_utils.dart';

export 'package:shared_ui/shared_ui.dart';

class PassengerTripCard extends StatelessWidget {
  final TripSummary trip;
  final VoidCallback onTap;
  final VoidCallback? onSelectSeats;

  const PassengerTripCard({
    super.key,
    required this.trip,
    required this.onTap,
    this.onSelectSeats,
  });

  String _coachClassLabel(String raw) {
    return switch (raw.toLowerCase()) {
      'executive' => 'Tourist Sofa',
      'sleeper' => 'Sleeper',
      'luxury' => 'VIP Luxury',
      _ => raw.toUpperCase(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final hasRating = trip.operatorRating != null && trip.reviewsCount > 0;
    final photoStatusText = trip.photosVerified
        ? 'Verified Photos'
        : trip.hasSamplePhotos
            ? 'Sample Preview'
            : 'Unverified Photos';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 132,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (trip.primaryPhotoUrl != null)
                    Image.network(
                      trip.primaryPhotoUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _CoachPlaceholder(trip: trip),
                    )
                  else
                    _CoachPlaceholder(trip: trip),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: RsColors.volcanic.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(RsRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (trip.operatorVerified) ...[
                            const Icon(Icons.verified,
                                size: 13, color: RsColors.iceBlue),
                            const SizedBox(width: 4),
                          ],
                          Text(
                            _coachClassLabel(trip.coachClass),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(RsRadii.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            hasRating ? Icons.star : Icons.new_releases_outlined,
                            size: 13,
                            color: hasRating
                                ? RsColors.warning
                                : RsColors.volcanic,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            hasRating
                                ? '${trip.operatorRating!.toStringAsFixed(1)} (${trip.reviewsCount})'
                                : 'New',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: RsColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: trip.photosVerified
                            ? RsColors.success
                            : RsColors.volcanic.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(RsRadii.sm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            trip.photosVerified
                                ? Icons.photo_camera_back_outlined
                                : Icons.info_outline,
                            size: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            photoStatusText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(RsSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.operatorName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15.5,
                                color: RsColors.ink,
                              ),
                            ),
                            Text(
                              '${trip.vehicleModel} • ${RsFormatters.dateShort(trip.departureTime)}',
                              style: const TextStyle(
                                  fontSize: 12, color: RsColors.inkMuted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            RsFormatters.currency(trip.baseFare,
                                currencyCode: trip.currency),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17.5,
                              color: RsColors.volcanic,
                            ),
                          ),
                          const Text(
                            'per seat',
                            style: TextStyle(
                                fontSize: 10.5, color: RsColors.inkMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: RsSpacing.sm),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            RsFormatters.timeHm(trip.departureTime),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: RsColors.ink,
                            ),
                          ),
                          Text(
                            trip.originCity,
                            style: const TextStyle(
                                fontSize: 11.5, color: RsColors.inkMuted),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Column(
                            children: [
                              Text(
                                RsFormatters.durationMinutes(
                                    trip.durationMinutes),
                                style: const TextStyle(
                                    fontSize: 11,
                                    color: RsColors.inkMuted,
                                    fontWeight: FontWeight.w600),
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(Icons.circle,
                                      size: 7, color: RsColors.volcanic),
                                  Expanded(
                                    child: Container(
                                        height: 1.5, color: RsColors.border),
                                  ),
                                  const Icon(Icons.directions_bus,
                                      size: 15, color: RsColors.signalOrange),
                                  Expanded(
                                    child: Container(
                                        height: 1.5, color: RsColors.border),
                                  ),
                                  const Icon(Icons.location_on,
                                      size: 12, color: RsColors.success),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            RsFormatters.timeHm(trip.arrivalTime),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: RsColors.ink,
                            ),
                          ),
                          Text(
                            trip.destinationCity,
                            style: const TextStyle(
                                fontSize: 11.5, color: RsColors.inkMuted),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: RsSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: RsColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(RsRadii.sm),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.trip_origin,
                                size: 12, color: RsColors.volcanic),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Board: ${trip.boardingPoint.isNotEmpty ? trip.boardingPoint : trip.originCity}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: RsColors.ink,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined,
                                size: 13, color: RsColors.success),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                'Drop: ${trip.dropoffPoint.isNotEmpty ? trip.dropoffPoint : trip.destinationCity}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11.5,
                                    color: RsColors.ink,
                                    fontWeight: FontWeight.w500),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: RsSpacing.sm),
                  Row(
                    children: [
                      const Icon(Icons.policy_outlined,
                          size: 13, color: RsColors.inkMuted),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          trip.cancellationPolicy,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 11, color: RsColors.inkMuted),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              trip.availableSeatsCount > 0
                                  ? '${trip.availableSeatsCount} seats open'
                                  : 'Sold out',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: trip.availableSeatsCount == 0
                                    ? RsColors.error
                                    : trip.availableSeatsCount <= 5
                                        ? const Color(0xFF916114)
                                        : RsColors.success,
                              ),
                            ),
                            if (trip.amenities.isNotEmpty)
                              Text(
                                trip.amenities
                                    .take(3)
                                    .map((a) => a.label)
                                    .join(' • '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 11, color: RsColors.inkMuted),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 126,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 40),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          onPressed: trip.availableSeatsCount > 0
                              ? (onSelectSeats ?? onTap)
                              : null,
                          child: const Text('Select Seats',
                              style: TextStyle(fontSize: 13)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoachPlaceholder extends StatelessWidget {
  final TripSummary trip;
  const _CoachPlaceholder({required this.trip});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [RsColors.volcanic, RsColors.volcanicSurface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_bus_filled,
                color: RsColors.iceBlue, size: 36),
            const SizedBox(height: 6),
            Text(
              trip.vehicleModel,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen warm gradient backdrop fading smoothly from `#E8C5A2` at the
/// top through `#F5E9DC` to `#F8F1E9` at the bottom.
class RsGradientBackground extends StatelessWidget {
  final Widget child;
  const RsGradientBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE8C5A2), Color(0xFFF5E9DC), Color(0xFFF8F1E9)],
          stops: [0.0, 0.35, 0.85],
        ),
      ),
      child: SafeArea(child: child),
    );
  }
}
