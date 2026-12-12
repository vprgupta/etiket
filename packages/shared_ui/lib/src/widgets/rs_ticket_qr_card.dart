import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../tokens.dart';
import 'rs_status_badge.dart';

class RsTicketQrCard extends StatelessWidget {
  final BookingRecord booking;

  const RsTicketQrCard({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: RsColors.surface,
        borderRadius: BorderRadius.circular(RsRadii.xl),
        border: Border.all(color: RsColors.border),
        boxShadow: [
          BoxShadow(
            color: RsColors.navy900.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(RsSpacing.lg),
            decoration: const BoxDecoration(
              color: RsColors.navy900,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(RsRadii.xl),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      booking.bookingReference,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        letterSpacing: 1.0,
                      ),
                    ),
                    RsStatusBadge(status: booking.status),
                  ],
                ),
                const SizedBox(height: RsSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.originCity,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            booking.boardingStopName,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward, color: RsColors.sky),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            booking.destinationCity,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            booking.dropoffStopName,
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 12),
                            textAlign: TextAlign.end,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: RsSpacing.md),
                Text(
                  '${RsFormatters.dateTimeShort(booking.departureTime)} • ${booking.operatorName} (${booking.vehicleModel})',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(RsSpacing.lg),
            child: Column(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in booking.passengers)
                      Chip(
                        avatar: const Icon(Icons.event_seat, size: 16),
                        label: Text('${p.seatCode} • ${p.fullName}'),
                      ),
                  ],
                ),
                const Divider(height: 28),
                if (booking.isConfirmed && booking.qrToken != null) ...[
                  SizedBox(
                    width: 148,
                    height: 148,
                    child: CustomPaint(
                      painter: _DeterministicQrPainter(booking.qrToken!),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Boarding Token: ${booking.qrToken}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: RsColors.inkMuted,
                    ),
                  ),
                ] else
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'QR boarding pass is issued only after server-verified payment confirmation.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: RsColors.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DeterministicQrPainter extends CustomPainter {
  final String payload;

  _DeterministicQrPainter(this.payload);

  @override
  void paint(Canvas canvas, Size size) {
    const grid = 21;
    final cell = size.width / grid;
    final paint = Paint()..color = RsColors.navy900;

    void drawFinder(int ox, int oy) {
      for (var y = 0; y < 7; y++) {
        for (var x = 0; x < 7; x++) {
          final border = x == 0 || x == 6 || y == 0 || y == 6;
          final inner = x >= 2 && x <= 4 && y >= 2 && y <= 4;
          if (border || inner) {
            canvas.drawRect(
              Rect.fromLTWH((ox + x) * cell, (oy + y) * cell, cell, cell),
              paint,
            );
          }
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(grid - 7, 0);
    drawFinder(0, grid - 7);

    var hash = 2166136261;
    for (final unit in payload.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }

    for (var y = 0; y < grid; y++) {
      for (var x = 0; x < grid; x++) {
        final inTopLeft = x < 8 && y < 8;
        final inTopRight = x >= grid - 8 && y < 8;
        final inBottomLeft = x < 8 && y >= grid - 8;
        if (inTopLeft || inTopRight || inBottomLeft) continue;

        final bit = ((hash >> ((x + y * 3) % 24)) ^ (x * 13 + y * 7)) & 1;
        if (bit == 1) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell * 0.92, cell * 0.92),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) =>
      oldDelegate.payload != payload;
}
