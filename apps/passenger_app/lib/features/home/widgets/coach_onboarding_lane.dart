import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Animated two-lane asphalt highway bus scene featuring two large standard
/// luxury coaches (ALPINE Left->Right & HIMALAYAN Right->Left) with:
/// - Air-suspension kneel, braking nose-dip, suspension bounce & air-brake puff
/// - Bi-fold body-matched doors + 2-step lit stairwell
/// - Under-coach luggage hatch & suitcase loading on ALPINE
/// - Articulated 2-leg walking stride & passenger-to-seat window illumination
/// - Driver cab micro-nod, rotating wheel spokes + cruise blur, and live LEDs
class CoachOnboardingLane extends StatefulWidget {
  final String fromCity;
  final String toCity;

  const CoachOnboardingLane({
    super.key,
    this.fromCity = 'Kathmandu',
    this.toCity = 'Pokhara',
  });

  @override
  State<CoachOnboardingLane> createState() => _CoachOnboardingLaneState();
}

class _CoachOnboardingLaneState extends State<CoachOnboardingLane>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  int _flashTicks = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _cityCode(String raw, String fallback) {
    final s = raw.trim().toLowerCase();
    if (s.isEmpty) return fallback;
    if (s.startsWith('kath')) return 'KTM';
    if (s.startsWith('pokh')) return 'PKR';
    if (s.startsWith('chit')) return 'CHT';
    if (s.startsWith('lumb')) return 'LMB';
    if (s.startsWith('butw')) return 'BTW';
    return raw.trim().substring(0, math.min(3, raw.trim().length)).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fromCode = _cityCode(widget.fromCity, 'KTM');
    final toCode = _cityCode(widget.toCity, 'PKR');

    return GestureDetector(
      onTap: () => setState(() => _flashTicks = 24),
      child: SizedBox(
        height: 112,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              if (_flashTicks > 0) _flashTicks--;
              return CustomPaint(
                painter: _EnhancedHighwayPainter(
                  t: _ctrl.value,
                  fromCode: fromCode,
                  toCode: toCode,
                  flashActive: _flashTicks > 0,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _EnhancedHighwayPainter extends CustomPainter {
  final double t;
  final String fromCode;
  final String toCode;
  final bool flashActive;

  _EnhancedHighwayPainter({
    required this.t,
    required this.fromCode,
    required this.toCode,
    required this.flashActive,
  });

  static const _ink = Color(0xFF172F36);
  static const _orange = Color(0xFFFF896F);
  static const _teal = Color(0xFF5B91A0);
  static const _deepTeal = Color(0xFF17333B);
  static const _glass = Color(0xFFCBE6E8);

  double _smoothstep(double e0, double e1, double x) {
    final u = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
    return u * u * (3 - 2 * u);
  }

  double _doorProgress(double start, double openEnd, double closeStart, double end) {
    if (t >= start && t < openEnd) return _smoothstep(start, openEnd, t);
    if (t >= openEnd && t <= closeStart) return 1.0;
    if (t > closeStart && t <= end) return 1.0 - _smoothstep(closeStart, end, t);
    return 0.0;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);

    final w = size.width;
    final roadTopY = size.height - 41;
    final roadBottomY = size.height - 4;
    final upperRoadY = roadTopY + 3;
    final blink = ((t * 36).floor() % 2) == 0;

    // 1. Ultra-Soft, Weightless Road Wash (blends seamlessly into Warm Sandstone)
    final roadRect = Rect.fromLTWH(0, roadTopY, w, size.height - roadTopY);
    canvas.drawRect(
      roadRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _ink.withValues(alpha: 0.0),
            _ink.withValues(alpha: 0.06),
            _ink.withValues(alpha: 0.08),
            _ink.withValues(alpha: 0.02),
          ],
          stops: const [0.0, 0.2, 0.8, 1.0],
        ).createShader(roadRect),
    );
    final dashPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..strokeWidth = 1.2;
    for (double x = 6; x < w; x += 22) {
      canvas.drawLine(
        Offset(x, roadTopY + 20),
        Offset(x + 10, roadTopY + 20),
        dashPaint,
      );
    }

    // Highway Milestone Sign
    _drawMilestone(canvas, Offset(w * 0.48, roadTopY - 19), '$fromCode ↔ $toCode');

    // -------------------------------------------------------------------------
    // 2. UPPER LANE: HIMALAYAN (Right -> Left)
    // -------------------------------------------------------------------------
    const upperScale = 0.94;
    final rightStopX = (w * 0.72).clamp(185.0, w - 68.0);
    final himStopX = rightStopX - 42.0;

    double himX;
    double himPitch = 0.0;
    bool himBraking = false;
    double himSpeedNorm = 0.0;
    if (t < 0.34) {
      final u = 1.0 - math.pow(1.0 - (t / 0.34), 3).toDouble();
      himX = (w + 30) - ((w + 30) - himStopX) * u;
      himSpeedNorm = (1.0 - t / 0.34);
      if (t > 0.25) {
        himPitch = -0.026 * _smoothstep(0.25, 0.33, t);
        himBraking = true;
      }
    } else if (t <= 0.68) {
      himX = himStopX;
      himBraking = true;
    } else {
      final u = math.pow((t - 0.68) / 0.32, 2.4).toDouble();
      himX = himStopX - (himStopX + 160) * u;
      himSpeedNorm = ((t - 0.68) / 0.32);
      if (t < 0.76) {
        himPitch = 0.019 * (1.0 - _smoothstep(0.68, 0.76, t));
      }
    }

    _drawStandardBusStop(canvas, Offset(rightStopX, upperRoadY + 2), scale: 0.86);

    final himDoor = _doorProgress(0.33, 0.37, 0.64, 0.68);
    double himBounce = himDoor > 0.2 ? 1.4 * himDoor : 0.0;
    if (t > 0.49 && t < 0.55) {
      himBounce -= 1.6 * math.sin(((t - 0.49) / 0.06) * math.pi);
    }
    if (t > 0.61 && t < 0.67) {
      himBounce -= 1.6 * math.sin(((t - 0.61) / 0.06) * math.pi);
    }

    final himWheelAngle = -(t * 16 * math.pi) * (himBraking ? 0.0 : 1.0);
    _drawLuxuryCoach(
      canvas,
      origin: Offset(himX, upperRoadY - 39 + himBounce),
      scale: upperScale,
      facingRight: false,
      bodyColor: _teal,
      bandColor: Colors.white,
      textColor: _ink,
      label: 'HIMALAYAN',
      ledText: '$toCode→$fromCode',
      doorOpen: himDoor,
      pitchRad: himPitch,
      wheelAngle: himWheelAngle,
      cruising: !himBraking && himSpeedNorm > 0.25,
      braking: himBraking,
      hazardOn: himDoor > 0.3 && blink,
      beamActive: flashActive || (!himBraking && himSpeedNorm > 0.2),
      boardedSeats: (t >= 0.51 && t < 0.96 ? 1 : 0) + (t >= 0.63 && t < 0.96 ? 1 : 0),
    );

    final himDoorX = himStopX + 38.5;
    _drawBoardingPassenger(
      canvas,
      startX: rightStopX - 6,
      doorX: himDoorX,
      groundY: upperRoadY + 2,
      startBoardT: 0.36,
      endBoardT: 0.51,
      resetStartT: 0.92,
      shirtColor: _orange,
      hasBackpack: true,
    );
    _drawBoardingPassenger(
      canvas,
      startX: rightStopX + 7,
      doorX: himDoorX,
      groundY: upperRoadY + 2,
      startBoardT: 0.48,
      endBoardT: 0.63,
      resetStartT: 0.93,
      shirtColor: _ink,
      hasBackpack: false,
    );

    // -------------------------------------------------------------------------
    // 3. FOREGROUND LANE: ALPINE (Left -> Right)
    // -------------------------------------------------------------------------
    const lowerScale = 1.06;
    final leftStopX = (w * 0.35).clamp(115.0, 175.0);
    final alpStopX = leftStopX - 104.0;

    double alpX;
    double alpPitch = 0.0;
    bool alpBraking = false;
    double alpSpeedNorm = 0.0;
    if (t < 0.22) {
      final u = 1.0 - math.pow(1.0 - (t / 0.22), 3).toDouble();
      alpX = -165 + (alpStopX + 165) * u;
      alpSpeedNorm = (1.0 - t / 0.22);
      if (t > 0.14) {
        alpPitch = 0.028 * _smoothstep(0.14, 0.21, t);
        alpBraking = true;
      }
    } else if (t <= 0.56) {
      alpX = alpStopX;
      alpBraking = true;
    } else {
      final u = math.pow((t - 0.56) / 0.44, 2.4).toDouble();
      alpX = alpStopX + (w + 170 - alpStopX) * u;
      alpSpeedNorm = ((t - 0.56) / 0.44);
      if (t < 0.64) {
        alpPitch = -0.021 * (1.0 - _smoothstep(0.56, 0.64, t));
      }
    }

    _drawStandardBusStop(canvas, Offset(leftStopX, roadBottomY), scale: 1.0);

    final alpDoor = _doorProgress(0.21, 0.25, 0.52, 0.56);
    double alpBounce = alpDoor > 0.2 ? 1.5 * alpDoor : 0.0;
    if (t > 0.36 && t < 0.42) {
      alpBounce -= 1.8 * math.sin(((t - 0.36) / 0.06) * math.pi);
    }
    if (t > 0.47 && t < 0.53) {
      alpBounce -= 1.8 * math.sin(((t - 0.47) / 0.06) * math.pi);
    }

    final hatchOpen = (t > 0.32 && t < 0.49)
        ? _smoothstep(0.32, 0.36, t) * (1.0 - _smoothstep(0.45, 0.49, t))
        : 0.0;
    final bagLoaded = t > 0.41 && t < 0.96;
    final airPuffProgress =
        (t >= 0.55 && t <= 0.62) ? ((t - 0.55) / 0.07) : -1.0;

    final alpWheelAngle = (t * 16 * math.pi) * (alpBraking ? 0.0 : 1.0);
    _drawLuxuryCoach(
      canvas,
      origin: Offset(alpX, roadBottomY - 46 + alpBounce),
      scale: lowerScale,
      facingRight: true,
      bodyColor: _orange,
      bandColor: Colors.white,
      textColor: _ink,
      label: 'ALPINE',
      ledText: '$fromCode→$toCode',
      doorOpen: alpDoor,
      pitchRad: alpPitch,
      wheelAngle: alpWheelAngle,
      cruising: !alpBraking && alpSpeedNorm > 0.25,
      braking: alpBraking,
      hazardOn: alpDoor > 0.3 && blink,
      beamActive: flashActive || (!alpBraking && alpSpeedNorm > 0.2),
      boardedSeats: (t >= 0.39 && t < 0.96 ? 1 : 0) + (t >= 0.50 && t < 0.96 ? 1 : 0),
      hatchOpen: hatchOpen,
      bagLoaded: bagLoaded,
      airPuffProgress: airPuffProgress,
    );

    final alpDoorX = alpStopX + 96.5;
    _drawBoardingPassenger(
      canvas,
      startX: leftStopX - 8,
      doorX: alpDoorX,
      groundY: roadBottomY,
      startBoardT: 0.24,
      endBoardT: 0.39,
      resetStartT: 0.90,
      shirtColor: const Color(0xFF1D7874),
      hasBackpack: true,
    );
    _drawBoardingPassenger(
      canvas,
      startX: leftStopX + 6,
      doorX: alpDoorX,
      groundY: roadBottomY,
      startBoardT: 0.35,
      endBoardT: 0.50,
      resetStartT: 0.91,
      shirtColor: _orange,
      hasBackpack: false,
      hideSuitcaseAfterT: 0.41,
    );

    canvas.restore();
  }

  void _drawMilestone(Canvas canvas, Offset pos, String text) {
    canvas.drawRect(
      Rect.fromLTWH(pos.dx + 18, pos.dy + 10, 2, 10),
      Paint()..color = _ink.withValues(alpha: 0.75),
    );
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(pos.dx, pos.dy, 42, 11),
      const Radius.circular(2.5),
    );
    canvas.drawRRect(rect, Paint()..color = Colors.white.withValues(alpha: 0.95));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: _ink,
          fontSize: 5.0,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx + 21 - tp.width / 2, pos.dy + 5.5 - tp.height / 2));
  }

  void _drawStandardBusStop(Canvas canvas, Offset ground, {required double scale}) {
    canvas.save();
    canvas.translate(ground.dx, ground.dy);
    canvas.scale(scale);

    // Glass back panel
    final glassRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, -28, 25, 27),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(
      glassRect,
      Paint()..color = Colors.white.withValues(alpha: 0.34),
    );
    canvas.drawRRect(
      glassRect,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Timetable board inside shelter
    final boardRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3.5, -24, 7.5, 10.5),
      const Radius.circular(1),
    );
    canvas.drawRRect(boardRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      boardRect,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
    canvas.drawLine(
      const Offset(5, -21),
      const Offset(9.5, -21),
      Paint()
        ..color = _orange
        ..strokeWidth = 1.0,
    );
    canvas.drawLine(
      const Offset(5, -18.5),
      const Offset(9.5, -18.5),
      Paint()
        ..color = _ink
        ..strokeWidth = 0.8,
    );

    // Cantilever roof & columns
    final roof = Path()
      ..moveTo(-3, -28)
      ..quadraticBezierTo(12.5, -32.5, 28, -28)
      ..lineTo(27, -25.5)
      ..lineTo(-2, -25.5)
      ..close();
    canvas.drawPath(roof, Paint()..color = _ink);
    canvas.drawRect(const Rect.fromLTWH(-1, -26, 2, 26), Paint()..color = _ink);
    canvas.drawRect(const Rect.fromLTWH(24, -26, 2, 26), Paint()..color = _ink);

    // Waiting bench
    final bench = RRect.fromRectAndRadius(
      const Rect.fromLTWH(3, -8.5, 18, 2.8),
      const Radius.circular(1),
    );
    canvas.drawRRect(bench, Paint()..color = _teal);
    canvas.drawRRect(
      bench,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );

    // Round Bus-Icon Stop Sign Pole
    canvas.drawRect(const Rect.fromLTWH(31, -31, 2, 31), Paint()..color = _ink);
    canvas.drawCircle(const Offset(32, -31), 5.5, Paint()..color = Colors.white);
    canvas.drawCircle(
      const Offset(32, -31),
      5.5,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(29.2, -33.4, 5.6, 4.2),
        const Radius.circular(1),
      ),
      Paint()..color = _orange,
    );
    canvas.drawRect(
      const Rect.fromLTWH(30, -32.6, 4, 1.5),
      Paint()..color = Colors.white,
    );

    canvas.restore();
  }

  void _drawBoardingPassenger(
    Canvas canvas, {
    required double startX,
    required double doorX,
    required double groundY,
    required double startBoardT,
    required double endBoardT,
    required double resetStartT,
    required Color shirtColor,
    required bool hasBackpack,
    double hideSuitcaseAfterT = 99.0,
  }) {
    double x = startX;
    double y = groundY;
    double opacity = 1.0;
    double scale = 1.0;
    double stride = 0.0;

    if (t >= startBoardT && t <= endBoardT) {
      final walkPhase =
          ((t - startBoardT) / (endBoardT - startBoardT)).clamp(0.0, 1.0);
      stride = math.sin(walkPhase * math.pi * 6) * 2.4;
      if (walkPhase < 0.65) {
        final u = _smoothstep(0.0, 0.65, walkPhase);
        x = startX + (doorX - startX) * u;
        y = groundY - math.sin(u * math.pi * 2.5).abs() * 1.5;
      } else {
        final u = _smoothstep(0.65, 1.0, walkPhase);
        x = doorX;
        y = groundY - 5.5 * u;
        scale = 1.0 - 0.18 * u;
        opacity = 1.0 - u;
      }
    } else if (t > endBoardT && t < resetStartT) {
      return;
    } else if (t >= resetStartT) {
      opacity = _smoothstep(resetStartT, (resetStartT + 0.05).clamp(0.0, 1.0), t);
    }

    if (opacity <= 0.02) return;

    canvas.save();
    canvas.translate(x, y);
    canvas.scale(scale);

    final inkPaint = Paint()..color = _ink.withValues(alpha: opacity);
    final shirtPaint = Paint()..color = shirtColor.withValues(alpha: opacity);

    final legPaint = Paint()
      ..color = _ink.withValues(alpha: opacity)
      ..strokeWidth = 2.1
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-1.4, -6.5), Offset(-1.8 + stride, 0), legPaint);
    canvas.drawLine(Offset(1.4, -6.5), Offset(1.8 - stride, 0), legPaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-3.2, -15, 6.4, 9),
        const Radius.circular(2.4),
      ),
      shirtPaint,
    );
    canvas.drawCircle(const Offset(0, -18.2), 2.9, inkPaint);

    if (hasBackpack) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(2.3, -14, 2.8, 5.8),
          const Radius.circular(1.1),
        ),
        Paint()..color = _orange.withValues(alpha: opacity),
      );
    } else if (t <= hideSuitcaseAfterT) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(4.2, -8.2, 5.2, 6.8),
          const Radius.circular(1.1),
        ),
        Paint()..color = const Color(0xFF2A4D56).withValues(alpha: opacity),
      );
      canvas.drawLine(
        const Offset(5.5, -11),
        const Offset(5.5, -8.2),
        Paint()
          ..color = _ink.withValues(alpha: opacity)
          ..strokeWidth = 1.1,
      );
    }

    canvas.restore();
  }

  void _drawLuxuryCoach(
    Canvas canvas, {
    required Offset origin,
    required double scale,
    required bool facingRight,
    required Color bodyColor,
    required Color bandColor,
    required Color textColor,
    required String label,
    required String ledText,
    required double doorOpen,
    required double pitchRad,
    required double wheelAngle,
    required bool cruising,
    required bool braking,
    required bool hazardOn,
    required bool beamActive,
    required int boardedSeats,
    double hatchOpen = 0.0,
    bool bagLoaded = false,
    double airPuffProgress = -1.0,
  }) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.scale(scale);

    if (!facingRight) {
      canvas.translate(132, 0);
      canvas.scale(-1, 1);
    }

    // Contact shadow on asphalt
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(66, 44.5), width: 120, height: 5.5),
      Paint()..color = _ink.withValues(alpha: 0.22),
    );

    // Braking / acceleration pitch around center
    canvas.translate(66, 36);
    canvas.rotate(pitchRad);
    canvas.translate(-66, -36);

    // Highway speed lines
    if (cruising) {
      final spd = Paint()
        ..color = Colors.white.withValues(alpha: 0.7)
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(const Offset(-10, 14), const Offset(3, 14), spd);
      canvas.drawLine(const Offset(-14, 22), const Offset(3, 22), spd);
    }

    // Headlight beam cone
    final beamRect = const Rect.fromLTWH(126, 25, 32, 16);
    final beamPath = Path()
      ..moveTo(126, 31)
      ..lineTo(158, 25)
      ..lineTo(158, 41)
      ..lineTo(126, 35)
      ..close();
    canvas.drawPath(
      beamPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFFFFF3B0).withValues(alpha: beamActive ? 0.65 : 0.15),
            const Color(0xFFFFF3B0).withValues(alpha: 0.0),
          ],
        ).createShader(beamRect),
    );

    final strokePaint = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Roof A/C Pod
    final acRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(30, 2, 46, 4.8),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(acRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      acRect,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Luxury Coach Body
    final bodyPath = Path()
      ..moveTo(10, 6.8)
      ..lineTo(110, 6.8)
      ..quadraticBezierTo(123, 6.8, 126, 18)
      ..lineTo(127, 34)
      ..quadraticBezierTo(127, 38.5, 121.5, 38.5)
      ..lineTo(10, 38.5)
      ..quadraticBezierTo(6, 38.5, 6, 34)
      ..lineTo(6, 11)
      ..quadraticBezierTo(6, 6.8, 10, 6.8)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = bodyColor);
    canvas.drawRect(
      const Rect.fromLTWH(6.5, 22.2, 119.5, 7.5),
      Paint()..color = bandColor,
    );
    canvas.drawPath(bodyPath, strokePaint);

    // Lower Luggage Bay + Animated Cargo Hatch
    final seamPaint = Paint()
      ..color = _ink.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.75;
    canvas.drawRect(const Rect.fromLTWH(40, 30.8, 17, 6.2), seamPaint);
    canvas.drawRect(const Rect.fromLTWH(59, 30.8, 17, 6.2), Paint()..color = _ink);
    if (bagLoaded) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(62, 32, 6.5, 4.2),
          const Radius.circular(0.8),
        ),
        Paint()..color = _teal,
      );
    }
    canvas.save();
    canvas.translate(0, -4.8 * hatchOpen);
    canvas.drawRect(
      const Rect.fromLTWH(59, 30.8, 17, 6.2),
      Paint()..color = const Color(0xFFFFBE98),
    );
    canvas.drawRect(const Rect.fromLTWH(59, 30.8, 17, 6.2), seamPaint);
    canvas.restore();

    // Tinted Panoramic Windows + Seated & Boarded Silhouettes
    final winPaint = Paint()..color = _deepTeal;
    for (final wx in [11.0, 29.0, 47.0, 65.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(wx, 10, 16, 10),
          const Radius.circular(1.8),
        ),
        winPaint,
      );
    }
    final basePax = Paint()..color = const Color(0xFF7FD1DA).withValues(alpha: 0.85);
    for (final cx in [19.0, 37.0]) {
      canvas.drawCircle(Offset(cx, 15.2), 2.0, basePax);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, 20), width: 6.2, height: 4.4),
        math.pi,
        math.pi,
        true,
        basePax,
      );
    }
    final boardedPaint = Paint()..color = const Color(0xFFFFE8A3);
    if (boardedSeats >= 1) {
      canvas.drawCircle(const Offset(55, 15.2), 2.1, boardedPaint);
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(55, 20), width: 6.4, height: 4.4),
        math.pi,
        math.pi,
        true,
        boardedPaint,
      );
    }
    if (boardedSeats >= 2) {
      canvas.drawCircle(const Offset(73, 15.2), 2.1, boardedPaint);
      canvas.drawArc(
        Rect.fromCenter(center: const Offset(73, 20), width: 6.4, height: 4.4),
        math.pi,
        math.pi,
        true,
        boardedPaint,
      );
    }

    // Warm Interior Doorway + 2-Step Stairwell + Body-Matched Bi-Fold Door
    final doorBay = RRect.fromRectAndRadius(
      const Rect.fromLTWH(85, 10, 11.5, 25),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(doorBay, Paint()..color = const Color(0xFFFFF3C4));
    final stepPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..strokeWidth = 1.0;
    canvas.drawLine(const Offset(86, 28), const Offset(95.5, 28), stepPaint);
    canvas.drawLine(const Offset(86, 31.5), const Offset(95.5, 31.5), stepPaint);
    canvas.drawRRect(
      doorBay,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    canvas.save();
    canvas.translate(85, 22);
    canvas.scale((1.0 - 0.82 * doorOpen).clamp(0.18, 1.0), 1.0);
    canvas.translate(-85, -22);
    final doorRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(85, 10, 11.5, 25),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(doorRect, Paint()..color = bodyColor);
    canvas.drawRect(
      const Rect.fromLTWH(85.5, 22.2, 10.5, 7.5),
      Paint()..color = bandColor,
    );
    canvas.drawRRect(
      doorRect,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(86.8, 11.5, 8, 9.2),
        const Radius.circular(1),
      ),
      Paint()..color = _glass,
    );
    canvas.restore();

    // Sloped Front Windshield + Driver + Steering Wheel
    final windshield = Path()
      ..moveTo(100, 10)
      ..lineTo(115, 10)
      ..quadraticBezierTo(121, 10.6, 123, 20)
      ..lineTo(100, 20)
      ..close();
    canvas.drawPath(windshield, Paint()..color = _glass);

    final driverNod = doorOpen > 0.4 ? math.sin(t * 24) * 0.7 : 0.0;
    canvas.drawCircle(Offset(108.5, 14.5 + driverNod), 2.1, Paint()..color = _ink);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(106.5, 12 + driverNod, 4.8, 1.4),
        const Radius.circular(0.7),
      ),
      Paint()..color = _orange,
    );
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(108.5, 20), width: 7.5, height: 5.5),
      math.pi,
      math.pi,
      true,
      Paint()..color = _ink,
    );
    canvas.drawLine(
      const Offset(113.5, 19.8),
      Offset(115.5 + pitchRad * 18, 16.5),
      Paint()
        ..color = _ink
        ..strokeWidth = 1.2
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      windshield,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.95,
    );

    // Live Destination LED on Roof Brow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(99, 7.6, 22, 3.3),
        const Radius.circular(1),
      ),
      Paint()..color = _ink,
    );
    canvas.save();
    if (!facingRight) {
      canvas.translate(110, 9.2);
      canvas.scale(-1, 1);
      canvas.translate(-110, -9.2);
    }
    final ledTp = TextPainter(
      text: TextSpan(
        text: ledText,
        style: const TextStyle(
          color: Color(0xFFFFF3B0),
          fontSize: 2.3,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    ledTp.paint(canvas, Offset(110 - ledTp.width / 2, 9.2 - ledTp.height / 2));
    canvas.restore();

    // Side Mirror, Brake Light, Blinking Hazard, Headlight
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(122.5, 11.5, 3.8, 5.8),
        const Radius.circular(1),
      ),
      Paint()..color = _ink,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(6, 30, 2.8, 4.5),
        const Radius.circular(0.8),
      ),
      Paint()
        ..color = const Color(0xFFFF3B30).withValues(alpha: braking ? 1.0 : 0.3),
    );
    if (hazardOn) {
      canvas.drawCircle(
        const Offset(9, 21.5),
        1.6,
        Paint()..color = const Color(0xFFFFB020),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(122.5, 31, 4.5, 3.2),
        const Radius.circular(1),
      ),
      Paint()..color = const Color(0xFFFFF3B0),
    );

    // Travel Name (un-mirrored if facing left)
    canvas.save();
    if (!facingRight) {
      canvas.translate(48, 26);
      canvas.scale(-1, 1);
      canvas.translate(-48, -26);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: textColor,
          fontSize: 6.4,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(48 - tp.width / 2, 26 - tp.height / 2));
    canvas.restore();

    // Air-Brake Puff
    if (airPuffProgress >= 0 && airPuffProgress <= 1) {
      canvas.drawCircle(
        Offset(4 - airPuffProgress * 10, 36),
        2 + airPuffProgress * 5,
        Paint()..color = Colors.white.withValues(alpha: 0.7 * (1 - airPuffProgress)),
      );
    }

    // Rotating Alloy Wheels + Cruise Blur
    for (final wx in [30.0, 100.0]) {
      canvas.save();
      canvas.translate(wx, 38.5);
      canvas.rotate(wheelAngle);
      canvas.drawCircle(Offset.zero, 6.8, Paint()..color = _ink);
      canvas.drawCircle(
        Offset.zero,
        6.8,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );
      if (cruising) {
        canvas.drawCircle(
          Offset.zero,
          4.2,
          Paint()
            ..color = const Color(0xFFCBD5E1).withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
      final spoke = Paint()
        ..color = const Color(0xFFCBD5E1)
        ..strokeWidth = 1.2;
      canvas.drawLine(const Offset(-3.5, 0), const Offset(3.5, 0), spoke);
      canvas.drawLine(const Offset(0, -3.5), const Offset(0, 3.5), spoke);
      canvas.drawCircle(Offset.zero, 1.9, Paint()..color = Colors.white);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EnhancedHighwayPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.fromCode != fromCode ||
      oldDelegate.toCode != toCode ||
      oldDelegate.flashActive != flashActive;
}
