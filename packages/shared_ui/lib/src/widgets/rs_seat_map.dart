import 'package:flutter/material.dart';
import 'package:shared_models/shared_models.dart';
import 'package:shared_utils/shared_utils.dart';
import '../tokens.dart';

class RsSeatMap extends StatefulWidget {
  final TripSeatMapResponse seatMap;
  final Set<String> selectedSeatCodes;
  final ValueChanged<TripSeat> onSeatTap;
  final Set<String>? highlightedSeatCodes;
  final int maxSelectable;

  const RsSeatMap({
    super.key,
    required this.seatMap,
    required this.selectedSeatCodes,
    required this.onSeatTap,
    this.highlightedSeatCodes,
    this.maxSelectable = 6,
  });

  @override
  State<RsSeatMap> createState() => _RsSeatMapState();
}

class _RsSeatMapState extends State<RsSeatMap> {
  int _activeDeck = 1;

  @override
  Widget build(BuildContext context) {
    final deckSeats =
        widget.seatMap.seats.where((s) => s.deck == _activeDeck).toList();
    final seatByCoord = <String, TripSeat>{
      for (final s in deckSeats) '${s.rowIdx}:${s.colIdx}': s,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.seatMap.totalDecks > 1) ...[
          SegmentedButton<int>(
            segments: [
              for (var d = 1; d <= widget.seatMap.totalDecks; d++)
                ButtonSegment(
                  value: d,
                  label: Text(d == 1 ? 'Lower Deck' : 'Upper Deck'),
                  icon: Icon(d == 1 ? Icons.layers : Icons.stairs),
                ),
            ],
            selected: {_activeDeck},
            onSelectionChanged: (sel) => setState(() => _activeDeck = sel.first),
          ),
          const SizedBox(height: RsSpacing.md),
        ],
        const _SeatLegend(),
        const SizedBox(height: RsSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: RsColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD8C6B4), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: RsColors.volcanic.withValues(alpha: 0.06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              // Front Cockpit Header
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFF4E8DC), Color(0xFFFAF6F2)],
                  ),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE5D7C9)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(RsRadii.sm),
                        border: Border.all(color: const Color(0xFFD9C3AE)),
                      ),
                      child: const Text(
                        'Entry →',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: RsColors.volcanic,
                        ),
                      ),
                    ),
                    const Text(
                      'FRONT',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: Color(0xFF8C735B),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: RsColors.volcanic,
                        borderRadius: BorderRadius.circular(RsRadii.sm),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.album_outlined,
                              size: 13, color: Color(0xFFE6CEB7)),
                          SizedBox(width: 4),
                          Text(
                            'Driver',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Window Side Hint Strip
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: const BoxDecoration(
                  color: Color(0xFFF8FBFB),
                  border: Border(
                    bottom: BorderSide(color: Color(0xFFE6EFEF)),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.window_rounded,
                            size: 12, color: Color(0xFF4A6266)),
                        SizedBox(width: 4),
                        Text(
                          'Left Window',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4A6266),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'AISLE',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.4,
                        color: Color(0xFF8BA0A3),
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Right Window',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF4A6266),
                          ),
                        ),
                        SizedBox(width: 4),
                        Icon(Icons.window_rounded,
                            size: 12, color: Color(0xFF4A6266)),
                      ],
                    ),
                  ],
                ),
              ),

              // Cabin Deck with Left/Right Ice-Blue Window Rails
              Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 12,
                    bottom: 12,
                    child: Container(
                      width: 5,
                      decoration: const BoxDecoration(
                        color: RsColors.iceBlue,
                        borderRadius: BorderRadius.horizontal(
                          right: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 12,
                    bottom: 12,
                    child: Container(
                      width: 5,
                      decoration: const BoxDecoration(
                        color: RsColors.iceBlue,
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
                    child: Column(
                      children: [
                        for (var r = 0; r < widget.seatMap.rows; r++) ...[
                          if (_isVipZoneHeader(r, seatByCoord))
                            const Padding(
                              padding: EdgeInsets.only(bottom: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'VIP SOFA',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: RsColors.volcanic,
                                    ),
                                  ),
                                  Text(
                                    'Extra Legroom',
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF4D96A0),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (_isStandardZoneHeader(r, seatByCoord))
                            Padding(
                              padding: const EdgeInsets.only(top: 2, bottom: 8),
                              child: Row(
                                children: [
                                  const Expanded(
                                    child: Divider(
                                        color: Color(0xFFDCE8E7), height: 1),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Text(
                                      'TOURIST CABIN',
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                        color: RsColors.inkMuted,
                                      ),
                                    ),
                                  ),
                                  const Expanded(
                                    child: Divider(
                                        color: Color(0xFFDCE8E7), height: 1),
                                  ),
                                ],
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var c = 0;
                                    c < widget.seatMap.columns;
                                    c++) ...[
                                  _buildColumnWidget(
                                    r: r,
                                    c: c,
                                    seat: seatByCoord['$r:$c'],
                                  ),
                                  if (c < widget.seatMap.columns - 1)
                                    const SizedBox(width: 6),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _isVipRow(int r, Map<String, TripSeat> seatByCoord) {
    for (var c = 0; c < widget.seatMap.columns; c++) {
      final s = seatByCoord['$r:$c'];
      if (s != null &&
          (s.seatType == 'vip' || s.seatType == 'recliner')) {
        return true;
      }
    }
    return false;
  }

  bool _isVipZoneHeader(int r, Map<String, TripSeat> seatByCoord) {
    return r == 0 && _isVipRow(0, seatByCoord);
  }

  bool _isStandardZoneHeader(int r, Map<String, TripSeat> seatByCoord) {
    if (r == 0) return false;
    return _isVipRow(r - 1, seatByCoord) && !_isVipRow(r, seatByCoord);
  }

  Widget _buildColumnWidget({
    required int r,
    required int c,
    required TripSeat? seat,
  }) {
    final isAisleCell =
        seat == null || seat.seatType == 'aisle' || seat.seatType == 'empty';
    if (isAisleCell) {
      // Narrower aisle column when it's explicitly an aisle/empty spacer
      final isMiddleAisle =
          widget.seatMap.columns >= 3 && c == widget.seatMap.columns ~/ 2;
      if (isMiddleAisle) {
        return SizedBox(
          width: 24,
          height: 60,
          child: Center(
            child: Text(
              '${r + 1}',
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF8FA2A5),
              ),
            ),
          ),
        );
      }
      return const Expanded(child: SizedBox(height: 60));
    }

    return Expanded(child: _buildCell(seat));
  }

  Widget _buildCell(TripSeat seat) {
    final isSelected = widget.selectedSeatCodes.contains(seat.seatCode);
    final isSelectable = seat.status == SeatStatus.available || isSelected;
    final isSleeper = seat.seatType == 'sleeper';
    final isVip = seat.seatType == 'vip' || seat.seatType == 'recliner';
    final isDimmed = widget.highlightedSeatCodes != null &&
        !widget.highlightedSeatCodes!.contains(seat.seatCode) &&
        !isSelected;

    final _SeatPalette palette;
    if (isSelected) {
      palette = const _SeatPalette(
        top: Color(0xFFFF8A65),
        front: RsColors.signalOrange,
        side: Color(0xFFC9471F),
        cushion: Color(0xFFFF6B3D),
        headrest: Colors.white,
        headrestEdge: Color(0xFFFFD8CC),
        armrest: Color(0xFFE65A30),
        text: Colors.white,
        subText: Color(0xFFFFF1EC),
        shadow: Color(0x61FF784F),
      );
    } else if (seat.status == SeatStatus.booked) {
      palette = const _SeatPalette(
        top: Color(0xFFE8EEED),
        front: Color(0xFFC5D0CE),
        side: Color(0xFFA8B5B3),
        cushion: Color(0xFFDCE4E3),
        headrest: Color(0xFFCED7D5),
        headrestEdge: Color(0xFFB5C0BE),
        armrest: Color(0xFFC6D0CE),
        text: Color(0xFF849396),
        subText: Color(0xFF94A2A5),
        shadow: Color(0x0F14272D),
      );
    } else if (seat.status == SeatStatus.held) {
      palette = const _SeatPalette(
        top: Color(0xFFFDF5E6),
        front: RsColors.warning,
        side: Color(0xFFB07820),
        cushion: Color(0xFFF7E5C4),
        headrest: Color(0xFFE5B767),
        headrestEdge: Color(0xFFC59238),
        armrest: Color(0xFFDDA54B),
        text: Color(0xFF7D500C),
        subText: Color(0xFF9C691A),
        shadow: Color(0x33D99A38),
      );
    } else if (seat.status == SeatStatus.blocked) {
      palette = const _SeatPalette(
        top: RsColors.errorSoft,
        front: RsColors.error,
        side: Color(0xFF9E3333),
        cushion: Color(0xFFF3DADA),
        headrest: Color(0xFFE3A6A6),
        headrestEdge: Color(0xFFC98282),
        armrest: Color(0xFFD98E8E),
        text: RsColors.error,
        subText: RsColors.error,
        shadow: Color(0x1AC84949),
      );
    } else if (isVip) {
      palette = const _SeatPalette(
        top: Color(0xFFEBF7F8),
        front: Color(0xFF4D96A0),
        side: Color(0xFF33717A),
        cushion: Color(0xFFD7EEF1),
        headrest: RsColors.volcanic,
        headrestEdge: Color(0xFF0B171A),
        armrest: Color(0xFF6BB3BC),
        text: RsColors.volcanic,
        subText: Color(0xFF3E6066),
        shadow: Color(0x2E4D96A0),
      );
    } else {
      palette = const _SeatPalette(
        top: Colors.white,
        front: RsColors.success,
        side: Color(0xFF235E42),
        cushion: Color(0xFFECF6F3),
        headrest: RsColors.iceBlue,
        headrestEdge: Color(0xFF7EB2B5),
        armrest: Color(0xFF8AC0C2),
        text: RsColors.volcanic,
        subText: Color(0xFF4D666A),
        shadow: Color(0x2414272D),
      );
    }

    final subLabel = seat.status == SeatStatus.booked
        ? 'SOLD'
        : seat.status == SeatStatus.held
            ? 'HELD'
            : seat.status == SeatStatus.blocked
                ? 'LOCKED'
                : RsFormatters.currency(seat.fare,
                    currencyCode: widget.seatMap.currency);

    return Semantics(
      button: isSelectable,
      label:
          'Seat ${seat.seatCode}, ${seat.seatType}, ${seat.status.name}, ${RsFormatters.currency(seat.fare, currencyCode: widget.seatMap.currency)}',
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: isDimmed ? 0.30 : 1.0,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, isSelected ? -3 : 0, 0),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: isSelectable ? () => widget.onSeatTap(seat) : null,
              borderRadius: BorderRadius.circular(RsRadii.md),
              child: SizedBox(
                height: isSleeper ? 70 : 60,
                child: CustomPaint(
                  painter: _SculptedSeatPainter(palette: palette),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 11, bottom: 5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isSleeper) ...[
                              Icon(Icons.airline_seat_flat,
                                  size: 11, color: palette.text),
                              const SizedBox(width: 2),
                            ],
                            Text(
                              seat.seatCode,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                                color: palette.text,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          subLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            height: 1.0,
                            color: palette.subText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SeatPalette {
  final Color top;
  final Color front;
  final Color side;
  final Color cushion;
  final Color headrest;
  final Color headrestEdge;
  final Color armrest;
  final Color text;
  final Color subText;
  final Color shadow;

  const _SeatPalette({
    required this.top,
    required this.front,
    required this.side,
    required this.cushion,
    required this.headrest,
    required this.headrestEdge,
    required this.armrest,
    required this.text,
    required this.subText,
    required this.shadow,
  });
}

class _SculptedSeatPainter extends CustomPainter {
  final _SeatPalette palette;

  const _SculptedSeatPainter({required this.palette});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Soft floor shadow
    final shadowPaint = Paint()..color = palette.shadow;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w / 2, h * 0.93),
        width: w * 0.78,
        height: h * 0.14,
      ),
      shadowPaint,
    );

    // 2. 3D Bottom Lip / Thickness
    final sidePaint = Paint()..color = palette.side;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.14, h * 0.66, w * 0.72, h * 0.23),
        const Radius.circular(8),
      ),
      sidePaint,
    );

    // 3. 3D Left & Right Armrests
    final armSidePaint = Paint()..color = palette.side;
    final armTopPaint = Paint()..color = palette.armrest;
    final armW = w * 0.10;
    final armH = h * 0.40;
    for (final leftX in [w * 0.04, w * 0.86]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(leftX, h * 0.33, armW, armH),
          const Radius.circular(4),
        ),
        armSidePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(leftX, h * 0.29, armW, armH * 0.88),
          const Radius.circular(4),
        ),
        armTopPaint,
      );
    }

    final borderPaint = Paint()
      ..color = palette.front
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    // 4. Seat Pan Cushion
    final cushionRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.50, w * 0.72, h * 0.30),
      const Radius.circular(8),
    );
    canvas.drawRRect(cushionRect, Paint()..color = palette.cushion);
    canvas.drawRRect(cushionRect, borderPaint);

    // 5. Sculpted Backrest
    final backRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.15, w * 0.68, h * 0.42),
      const Radius.circular(9),
    );
    canvas.drawRRect(backRect, Paint()..color = palette.top);
    canvas.drawRRect(backRect, borderPaint);

    // 6. 3D Headrest Pillow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.25, h * 0.05, w * 0.50, h * 0.17),
        const Radius.circular(6),
      ),
      Paint()..color = palette.headrestEdge,
    );
    final headRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.25, h * 0.03, w * 0.50, h * 0.16),
      const Radius.circular(5.5),
    );
    canvas.drawRRect(headRect, Paint()..color = palette.headrest);
    canvas.drawRRect(
      headRect,
      Paint()
        ..color = palette.front
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _SculptedSeatPainter oldDelegate) =>
      oldDelegate.palette != palette;
}

class _SeatLegend extends StatelessWidget {
  const _SeatLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: const [
        _LegendDot(
            label: 'Open',
            color: RsColors.surface,
            borderColor: RsColors.success),
        _LegendDot(
            label: 'Selected',
            color: RsColors.signalOrange,
            borderColor: RsColors.signalOrange),
        _LegendDot(
            label: 'Held',
            color: RsColors.warningSoft,
            borderColor: RsColors.warning),
        _LegendDot(
            label: 'Sold',
            color: RsColors.surfaceAlt,
            borderColor: RsColors.border),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  final String label;
  final Color color;
  final Color borderColor;

  const _LegendDot({
    required this.label,
    required this.color,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.5),
            border: Border.all(color: borderColor, width: 1.5),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            color: RsColors.inkMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
