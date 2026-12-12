import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';
import '../../../design_system/passenger_design_system.dart';

/// Compact Explore Journey coach card with a 104px coach preview banner,
/// timeline, seat fill progress bar, top amenities, and dual action buttons.
class ExploreCoachCard extends StatelessWidget {
  final TripSummary trip;
  final VoidCallback onBusInfo;
  final VoidCallback onSelectSeats;

  const ExploreCoachCard({
    super.key,
    required this.trip,
    required this.onBusInfo,
    required this.onSelectSeats,
  });

  Color _operatorAccent(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('green')) return const Color(0xFF1D7874);
    if (lower.contains('himalay')) return const Color(0xFF4BA3AD);
    if (lower.contains('rainbow') || lower.contains('night')) {
      return RsColors.volcanic;
    }
    return RsColors.signalOrange;
  }

  String _operatorBadge(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'COACH';
    return parts.first.toUpperCase();
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${h.toString().padLeft(2, '0')}:$m $period';
  }

  String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  @override
  Widget build(BuildContext context) {
    final accent = _operatorAccent(trip.operatorName);
    final badge = _operatorBadge(trip.operatorName);
    final lowSeats = trip.availableSeatsCount <= 5;
    final total = trip.totalSeatsCount > 0 ? trip.totalSeatsCount : 30;
    final fillRatio =
        ((total - trip.availableSeatsCount) / total).clamp(0.08, 1.0);
    final ratingText =
        trip.operatorRating != null ? trip.operatorRating!.toStringAsFixed(1) : '4.8';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: lowSeats
              ? RsColors.signalOrange.withValues(alpha: 0.55)
              : const Color(0xFFE6DDD4),
        ),
        boxShadow: [
          BoxShadow(
            color: RsColors.volcanic.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 104px Full-Bleed Warm Sandstone Coach Banner (matches mockup 1:1)
          Container(
            height: 104,
            width: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFFF5EDE4),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE7EEF0)),
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _CoachIllustration(accent: accent, badge: badge),
                Positioned(
                  top: 8,
                  left: 10,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.9,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFE6DDD4)),
                        ),
                        child: Text(
                          trip.coachClass,
                          style: const TextStyle(
                            color: RsColors.volcanic,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.95),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFD8BE)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '★',
                          style: TextStyle(
                            color: RsColors.signalOrange,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          ratingText,
                          style: const TextStyle(
                            color: RsColors.volcanic,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Compact Card Body
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Operator + Seats Left
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        trip.operatorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: RsColors.volcanic,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${trip.availableSeatsCount} seats left',
                      style: TextStyle(
                        color: lowSeats
                            ? RsColors.signalOrange
                            : const Color(0xFF1D7874),
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Compact Timeline
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatTime(trip.departureTime),
                          style: const TextStyle(
                            color: RsColors.volcanic,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          trip.boardingPoint,
                          style: const TextStyle(
                            color: Color(0xFF5C6F73),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          children: [
                            Text(
                              _formatDuration(trip.durationMinutes),
                              style: const TextStyle(
                                color: Color(0xFF5C6F73),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: RsColors.volcanic,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const Expanded(
                                  child: Divider(
                                    height: 2,
                                    thickness: 1.5,
                                    color: Color(0xFFE6DDD4),
                                  ),
                                ),
                                Container(
                                  width: 8,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: RsColors.signalOrange,
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                ),
                                const Expanded(
                                  child: Divider(
                                    height: 2,
                                    thickness: 1.5,
                                    color: Color(0xFFE6DDD4),
                                  ),
                                ),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: RsColors.volcanic,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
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
                          _formatTime(trip.arrivalTime),
                          style: const TextStyle(
                            color: RsColors.volcanic,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          trip.dropoffPoint,
                          style: const TextStyle(
                            color: Color(0xFF5C6F73),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Top Amenities + Seat Fill Progress Bar
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: trip.amenities.take(3).map((a) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F8F8),
                              borderRadius: BorderRadius.circular(5),
                              border:
                                  Border.all(color: const Color(0xFFE1ECEE)),
                            ),
                            child: Text(
                              a.label,
                              style: const TextStyle(
                                color: Color(0xFF475B5F),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 56,
                      height: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: fillRatio,
                          backgroundColor: const Color(0xFFE5EFF0),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            lowSeats
                                ? RsColors.signalOrange
                                : const Color(0xFF4BA3AD),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                const Divider(height: 1, color: Color(0xFFEDF3F4)),
                const SizedBox(height: 8),

                // Compact Price & CTA Footer
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${trip.currency} ${trip.baseFare.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: RsColors.volcanic,
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            '/ seat',
                            style: TextStyle(
                              color: Color(0xFF66777A),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton(
                      onPressed: onBusInfo,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: RsColors.volcanic,
                        side: const BorderSide(color: Color(0xFFE6DDD4)),
                        backgroundColor: const Color(0xFFF8FBFB),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      child: const Text(
                        'Bus Info',
                        style: TextStyle(
                            fontSize: 10.5, fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: onSelectSeats,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF896F),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 7),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                      ),
                      child: const Text(
                        'Select Seat →',
                        style: TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoachIllustration extends StatelessWidget {
  final Color accent;
  final String badge;

  const _CoachIllustration({required this.accent, required this.badge});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _CoachBannerPainter(accent: accent, badge: badge),
    );
  }
}

class _CoachBannerPainter extends CustomPainter {
  final Color accent;
  final String badge;

  _CoachBannerPainter({required this.accent, required this.badge});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    // Warm Sandstone studio backdrop
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF5EDE4),
    );

    const ink = Color(0xFF172F36);

    // Full-width subtle road strip
    final roadTop = size.height * (70.0 / 92.0);
    canvas.drawRect(
      Rect.fromLTWH(0, roadTop, size.width, size.height - roadTop),
      Paint()..color = ink.withValues(alpha: 0.11),
    );
    final dashY = size.height * (81.0 / 92.0);
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = 1.8;
    for (double x = 8; x < size.width - 8; x += 21) {
      canvas.drawLine(Offset(x, dashY), Offset(x + 12, dashY), dashPaint);
    }

    // Uniform scale centered horizontally so coach & wheels keep exact proportions
    final s = size.height / 92.0;
    final coachWidth = 280.0 * s;
    canvas.translate((size.width - coachWidth) / 2.0, 0);
    canvas.scale(s, s);

    // Roof A/C
    final acRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(86, 13, 76, 8),
      const Radius.circular(4),
    );
    canvas.drawRRect(acRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      acRect,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Coach body
    final body = Path()
      ..moveTo(28, 21)
      ..lineTo(224, 21)
      ..quadraticBezierTo(248, 21, 254, 43)
      ..lineTo(255, 65)
      ..quadraticBezierTo(255, 71, 246, 71)
      ..lineTo(28, 71)
      ..quadraticBezierTo(21, 71, 21, 65)
      ..lineTo(21, 29)
      ..quadraticBezierTo(21, 21, 28, 21)
      ..close();

    canvas.drawPath(body, Paint()..color = accent);

    // White livery band
    canvas.drawRect(
      const Rect.fromLTWH(22, 45, 232, 12),
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // Badge text on livery
    final tp = TextPainter(
      text: TextSpan(
        text: badge,
        style: const TextStyle(
          color: ink,
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(122 - tp.width / 2, 51 - tp.height / 2));

    // Panoramic windows
    final winPaint = Paint()..color = const Color(0xFF17333B);
    for (final wx in [31.0, 66.0, 101.0, 136.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(wx, 26, 30, 16),
          const Radius.circular(2.5),
        ),
        winPaint,
      );
    }

    // Boarding door
    final doorRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(171, 26, 17, 39),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(doorRect, Paint()..color = const Color(0xFF214650));
    canvas.drawRRect(
      doorRect,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Sloped front windshield
    final windshield = Path()
      ..moveTo(194, 26)
      ..lineTo(228, 26)
      ..quadraticBezierTo(242, 27, 246, 42)
      ..lineTo(194, 42)
      ..close();
    canvas.drawPath(windshield, Paint()..color = const Color(0xFFCBE6E8));
    canvas.drawPath(
      windshield,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Headlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(246, 59, 8, 5),
        const Radius.circular(1.8),
      ),
      Paint()..color = const Color(0xFFFFF3B0),
    );

    // Alloy wheels
    for (final wx in [66.0, 206.0]) {
      canvas.drawCircle(Offset(wx, 71), 11, Paint()..color = ink);
      canvas.drawCircle(
        Offset(wx, 71),
        11,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
      canvas.drawCircle(
        Offset(wx, 71),
        4,
        Paint()..color = const Color(0xFFCBD5E1),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CoachBannerPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.badge != badge;
}
