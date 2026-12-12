import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../design_system/passenger_design_system.dart';

class EtiketSplashScreen extends StatefulWidget {
  final Widget nextScreen;
  final Duration duration;

  const EtiketSplashScreen({
    super.key,
    required this.nextScreen,
    this.duration = const Duration(seconds: 10),
  });

  @override
  State<EtiketSplashScreen> createState() => _EtiketSplashScreenState();
}

class _EtiketSplashScreenState extends State<EtiketSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _navTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9500),
    )..repeat();

    _navTimer = Timer(widget.duration, _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => widget.nextScreen,
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8C5A2),
              Color(0xFFF5E9DC),
              Color(0xFFF3E6D8),
              Color(0xFF1D353B),
            ],
            stops: [0.0, 0.36, 0.64, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const Spacer(flex: 2),
              // Bespoke Single-Color Modern ETIKET Wordmark
              Semantics(
                label: 'ETIKET',
                child: const SizedBox(
                  width: 215,
                  height: 38,
                  child: CustomPaint(painter: _EtiketWordmarkPainter()),
                ),
              ),
              const SizedBox(height: 14),
              // Editorial TRAVEL ALL NEPAL Lockup
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 1.5,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, Color(0xFFE6DDD4)],
                          ),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 3,
                            backgroundColor: RsColors.signalOrange,
                          ),
                          SizedBox(width: 7),
                          Text(
                            'TRAVEL ALL NEPAL',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 2.6,
                              color: RsColors.volcanic,
                            ),
                          ),
                          SizedBox(width: 7),
                          CircleAvatar(
                            radius: 3,
                            backgroundColor: RsColors.signalOrange,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Container(
                        height: 1.5,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFE6DDD4), Colors.transparent],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Every highway. Every seat.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF5A493C),
                ),
              ),
              const Spacer(flex: 1),
              // Full-bleed Multi-Lane Nepal Highway Scene
              SizedBox(
                width: double.infinity,
                height: 340,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, __) => CustomPaint(
                    painter: _NepalHighwayScenePainter(t: _controller.value),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EtiketWordmarkPainter extends CustomPainter {
  const _EtiketWordmarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 184.0;
    final sy = size.height / 32.0;

    final p = Paint()
      ..color = RsColors.volcanic
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2 * sx
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    Path mapPath(void Function(Path path) build) {
      final path = Path();
      build(path);
      return path;
    }

    // E
    canvas.drawPath(
      mapPath((path) {
        path.moveTo(18 * sx, 5 * sy);
        path.lineTo(5 * sx, 5 * sy);
        path.quadraticBezierTo(2 * sx, 5 * sy, 2 * sx, 8 * sy);
        path.lineTo(2 * sx, 24 * sy);
        path.quadraticBezierTo(2 * sx, 27 * sy, 5 * sx, 27 * sy);
        path.lineTo(18 * sx, 27 * sy);
        path.moveTo(2 * sx, 16 * sy);
        path.lineTo(14 * sx, 16 * sy);
      }),
      p,
    );

    // T
    canvas.drawPath(
      mapPath((path) {
        path.moveTo(30 * sx, 5 * sy);
        path.lineTo(50 * sx, 5 * sy);
        path.moveTo(40 * sx, 5 * sy);
        path.lineTo(40 * sx, 27 * sy);
      }),
      p,
    );

    // I
    canvas.drawLine(Offset(64 * sx, 5 * sy), Offset(64 * sx, 27 * sy), p);

    // K
    canvas.drawPath(
      mapPath((path) {
        path.moveTo(80 * sx, 5 * sy);
        path.lineTo(80 * sx, 27 * sy);
        path.moveTo(95 * sx, 5 * sy);
        path.lineTo(81 * sx, 16 * sy);
        path.lineTo(96 * sx, 27 * sy);
      }),
      p,
    );

    // E
    canvas.drawPath(
      mapPath((path) {
        path.moveTo(126 * sx, 5 * sy);
        path.lineTo(113 * sx, 5 * sy);
        path.quadraticBezierTo(110 * sx, 5 * sy, 110 * sx, 8 * sy);
        path.lineTo(110 * sx, 24 * sy);
        path.quadraticBezierTo(110 * sx, 27 * sy, 113 * sx, 27 * sy);
        path.lineTo(126 * sx, 27 * sy);
        path.moveTo(110 * sx, 16 * sy);
        path.lineTo(122 * sx, 16 * sy);
      }),
      p,
    );

    // T
    canvas.drawPath(
      mapPath((path) {
        path.moveTo(138 * sx, 5 * sy);
        path.lineTo(158 * sx, 5 * sy);
        path.moveTo(148 * sx, 5 * sy);
        path.lineTo(148 * sx, 27 * sy);
      }),
      p,
    );

    canvas.drawCircle(
      Offset(170 * sx, 25 * sy),
      2.6 * sx,
      Paint()..color = RsColors.volcanic,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NepalHighwayScenePainter extends CustomPainter {
  final double t;

  const _NepalHighwayScenePainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final roadTop = h - 188.0; // Expanded multi-lane highway height = 188px

    // 1. Warm Dawn Sun behind Himalayas
    final sunCenter = Offset(w * 0.5, roadTop - 54);
    canvas.drawCircle(
      sunCenter,
      44,
      Paint()
        ..color = const Color(0xFFFFE49E).withValues(alpha: 0.48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawCircle(
      sunCenter,
      24,
      Paint()..color = const Color(0xFFFFF7DC).withValues(alpha: 0.92),
    );

    // 2. Parallax Himalayas (strictly above roadTop)
    final mtnShift = math.sin(t * math.pi * 2) * 10;
    canvas.save();
    canvas.translate(mtnShift, 0);

    final farMtn = Path()
      ..moveTo(-30, roadTop)
      ..lineTo(w * 0.10, roadTop - 56)
      ..lineTo(w * 0.24, roadTop - 22)
      ..lineTo(w * 0.38, roadTop - 78)
      ..lineTo(w * 0.54, roadTop - 30)
      ..lineTo(w * 0.70, roadTop - 72)
      ..lineTo(w * 0.86, roadTop - 26)
      ..lineTo(w + 30, roadTop - 50)
      ..lineTo(w + 30, roadTop)
      ..close();
    canvas.drawPath(
      farMtn,
      Paint()..color = const Color(0xFF88BFC6).withValues(alpha: 0.52),
    );

    final midMtn = Path()
      ..moveTo(-30, roadTop)
      ..lineTo(w * 0.16, roadTop - 66)
      ..lineTo(w * 0.32, roadTop - 24)
      ..lineTo(w * 0.49, roadTop - 92)
      ..lineTo(w * 0.67, roadTop - 32)
      ..lineTo(w * 0.82, roadTop - 74)
      ..lineTo(w + 30, roadTop - 20)
      ..lineTo(w + 30, roadTop)
      ..close();
    canvas.drawPath(
      midMtn,
      Paint()..color = const Color(0xFF5A96A0).withValues(alpha: 0.80),
    );

    void drawSnowCap(double cx, double topY, double spread) {
      final cap = Path()
        ..moveTo(cx, topY)
        ..lineTo(cx - spread, topY + spread * 1.15)
        ..lineTo(cx - spread * 0.3, topY + spread * 0.85)
        ..lineTo(cx + spread * 0.2, topY + spread * 1.2)
        ..lineTo(cx + spread, topY + spread * 1.15)
        ..close();
      canvas.drawPath(
          cap, Paint()..color = Colors.white.withValues(alpha: 0.9));
    }

    drawSnowCap(w * 0.49, roadTop - 92, 18);
    drawSnowCap(w * 0.16, roadTop - 66, 13);
    drawSnowCap(w * 0.82, roadTop - 74, 14);
    canvas.restore();

    // 3. Roadside Environment (Pine trees, Leafy trees, Milestone, Prayer Flags)
    for (final offset in [0.0, 0.5]) {
      final x = w + 60 - (((t * 1.3 + offset) % 1.0) * (w + 130));
      if (offset == 0.0) {
        // Pine tree
        final pine = Path()
          ..moveTo(x, roadTop - 32)
          ..lineTo(x - 11, roadTop - 13)
          ..lineTo(x + 11, roadTop - 13)
          ..close()
          ..moveTo(x, roadTop - 22)
          ..lineTo(x - 13, roadTop - 4)
          ..lineTo(x + 13, roadTop - 4)
          ..close();
        canvas.drawPath(
          pine,
          Paint()..color = const Color(0xFF254C52).withValues(alpha: 0.85),
        );
        canvas.drawRect(
          Rect.fromLTWH(x - 2, roadTop - 4, 4, 4),
          Paint()..color = RsColors.volcanic,
        );
        // Kilometer milestone post
        final mx = x + 22;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(mx, roadTop - 16, 10, 16),
            topLeft: const Radius.circular(5),
            topRight: const Radius.circular(5),
          ),
          Paint()..color = Colors.white,
        );
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(mx, roadTop - 16, 10, 6),
            topLeft: const Radius.circular(5),
            topRight: const Radius.circular(5),
          ),
          Paint()..color = RsColors.signalOrange,
        );
      } else {
        // Leafy Himalayan tree
        canvas.drawRect(
          Rect.fromLTWH(x - 2, roadTop - 12, 4, 12),
          Paint()..color = RsColors.volcanic,
        );
        canvas.drawCircle(
          Offset(x, roadTop - 19),
          9,
          Paint()..color = const Color(0xFF326B64),
        );
        canvas.drawCircle(
          Offset(x - 5, roadTop - 16),
          6,
          Paint()..color = const Color(0xFF3E7E76),
        );
        // Roadside Prayer Flags
        final fx = x + 20;
        final polePaint = Paint()
          ..color = RsColors.volcanic
          ..strokeWidth = 1.5;
        canvas.drawLine(Offset(fx, roadTop - 24), Offset(fx, roadTop), polePaint);
        canvas.drawLine(
            Offset(fx + 28, roadTop - 20), Offset(fx + 28, roadTop), polePaint);
        final flagColors = [
          const Color(0xFF4FA3B8),
          Colors.white,
          RsColors.signalOrange,
          const Color(0xFF32805B),
        ];
        for (var i = 0; i < 4; i++) {
          canvas.drawRect(
            Rect.fromLTWH(fx + 3 + i * 6.0, roadTop - 22 + i * 0.6, 4.5, 5),
            Paint()..color = flagColors[i],
          );
        }
      }
    }

    // 4. Multi-Lane Asphalt Highway (roadTop down to bottom edge h)
    canvas.drawRect(
      Rect.fromLTWH(0, roadTop, w, h - roadTop),
      Paint()..color = const Color(0xFF1D353B),
    );
    // Far opposite lane tint
    canvas.drawRect(
      Rect.fromLTWH(0, roadTop, w, 40),
      Paint()..color = const Color(0xFF244148).withValues(alpha: 0.75),
    );
    // Lower foreground lane tint
    canvas.drawRect(
      Rect.fromLTWH(0, roadTop + 124, w, h - (roadTop + 124)),
      Paint()..color = const Color(0xFF172C31).withValues(alpha: 0.85),
    );
    // Guardrail on far shoulder
    canvas.drawRect(
      Rect.fromLTWH(0, roadTop - 2, w, 4.5),
      Paint()..color = const Color(0xFFCBE6E8).withValues(alpha: 0.85),
    );

    // Yellow center dashed divider (between Lane 1 & Lane 2)
    final dashOffset = (t * 5) % 1.0 * 48.0;
    final yellowDash = Paint()
      ..color = const Color(0xFFFFD580).withValues(alpha: 0.90);
    for (double x = -48.0 - dashOffset; x < w + 48; x += 48.0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, roadTop + 40, 26, 4),
          const Radius.circular(2),
        ),
        yellowDash,
      );
    }

    // White dashed lane divider (between Lane 2 & Lane 3)
    final whiteDash = Paint()
      ..color = const Color(0xFFCBE6E8).withValues(alpha: 0.55);
    for (double x = -48.0 - dashOffset; x < w + 48; x += 52.0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, roadTop + 122, 22, 2.5),
          const Radius.circular(1.5),
        ),
        whiteDash,
      );
    }

    // Route ticker at bottom of highway
    final tp = TextPainter(
      text: const TextSpan(
        text: 'KATHMANDU  •  POKHARA  •  CHITWAN',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 2.0,
          color: RsColors.iceBlue,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((w - tp.width) / 2, h - 22));

    // 4b. Multiple Bus Stop Shelters on Far Roadside Shoulder
    final stop1X = w * 0.28;
    final stop2X = w * 0.75;
    _drawBusStopShelter(canvas, stop1X, roadTop, label: 'KTM');
    _drawBusStopShelter(canvas, stop2X, roadTop, label: 'MGL');

    // 5. FAR LANE ONCOMING VEHICLES (Right -> Left)
    final oncoming1X = w + 80 - ((t * 2.4) % 1.0) * (w + 180);
    _drawOncomingSuv(canvas, oncoming1X, roadTop + 34, t * 2.4);

    final oncoming2X = w + 80 - (((t * 2.4 + 0.5) % 1.0) * (w + 180));
    _drawOncomingMicrobus(canvas, oncoming2X, roadTop + 34, t * 2.4);

    // 6. MIDDLE LANE: ETIKET COACH STOPS AT STOP 1 -> BOARDS 2 -> STOPS AT STOP 2 -> BOARDS 2 -> DEPARTS
    final stop1CoachCenterX = stop1X - 62.0; // aligns front door with Stop 1
    final stop2CoachCenterX = stop2X - 62.0; // aligns front door with Stop 2
    final double busCenterX;
    final double bobY;
    final double wheelSpin;
    final double doorOpen;

    if (t < 0.14) {
      // Pull into Stop 1
      final p = Curves.easeOutCubic.transform(t / 0.14);
      busCenterX = ui.lerpDouble(-140.0, stop1CoachCenterX, p)!;
      bobY = math.sin(t * math.pi * 24) * 1.1 * (1.0 - p);
      wheelSpin = p * math.pi * 8;
      doorOpen = 0.0;
    } else if (t < 0.42) {
      // Board 2 passengers at Stop 1
      busCenterX = stop1CoachCenterX;
      bobY = 0.0;
      wheelSpin = math.pi * 8;
      final bp = (t - 0.14) / 0.28;
      doorOpen = bp < 0.15
          ? bp / 0.15
          : bp < 0.85
              ? 1.0
              : (1.0 - bp) / 0.15;
    } else if (t < 0.56) {
      // Drive from Stop 1 -> Stop 2
      final p = Curves.easeInOutCubic.transform((t - 0.42) / 0.14);
      busCenterX = ui.lerpDouble(stop1CoachCenterX, stop2CoachCenterX, p)!;
      bobY = math.sin(t * math.pi * 24) * 1.1;
      wheelSpin = math.pi * 8 + p * math.pi * 8;
      doorOpen = 0.0;
    } else if (t < 0.84) {
      // Board 2 more passengers at Stop 2
      busCenterX = stop2CoachCenterX;
      bobY = 0.0;
      wheelSpin = math.pi * 16;
      final bp = (t - 0.56) / 0.28;
      doorOpen = bp < 0.15
          ? bp / 0.15
          : bp < 0.85
              ? 1.0
              : (1.0 - bp) / 0.15;
    } else {
      // Depart off right edge
      final p = Curves.easeInCubic.transform((t - 0.84) / 0.16);
      busCenterX = ui.lerpDouble(stop2CoachCenterX, w + 165.0, p)!;
      bobY = math.sin(t * math.pi * 24) * 1.1;
      wheelSpin = math.pi * 16 + p * math.pi * 10;
      doorOpen = 0.0;
    }

    // Track how many passengers have boarded so windows fill up progressively
    int boardedCount = 0;
    if (t >= 0.28) boardedCount++;
    if (t >= 0.37) boardedCount++;
    if (t >= 0.70) boardedCount++;
    if (t >= 0.79) boardedCount++;

    _drawStandardEtiketCoach(
      canvas,
      busCenterX,
      roadTop + 114 + bobY,
      wheelSpin,
      doorOpen: doorOpen,
      occupiedWindows: (1 + boardedCount).clamp(1, 5),
    );

    // Draw waiting & boarding passengers at Stop 1 (2 people) and Stop 2 (2 people)
    void drawStopPassenger({
      required double stopX,
      required double waitOffsetX,
      required double walkStartT,
      required double walkEndT,
      required Color jacketColor,
      required Color packColor,
    }) {
      if (t >= walkEndT) return; // Already boarded onto the coach
      double walkFrac = 0.0;
      if (t > walkStartT) {
        walkFrac = Curves.easeInOut.transform(
            ((t - walkStartT) / (walkEndT - walkStartT)).clamp(0.0, 1.0));
      }
      final px = ui.lerpDouble(stopX + waitOffsetX, stopX + 1.0, walkFrac)!;
      final py = ui.lerpDouble(roadTop + 2.0, roadTop + 112.0, walkFrac)!;
      final stepBounce = walkFrac > 0.0 && walkFrac < 1.0
          ? math.sin(walkFrac * math.pi * 8).abs() * 2.5
          : 0.0;
      _drawBoardingPassenger(
        canvas,
        px,
        py - stepBounce,
        walkFrac,
        jacketColor: jacketColor,
        packColor: packColor,
      );
    }

    // Stop 1 passengers
    drawStopPassenger(
      stopX: stop1X,
      waitOffsetX: -12.0,
      walkStartT: 0.16,
      walkEndT: 0.28,
      jacketColor: const Color(0xFF2B6068),
      packColor: RsColors.signalOrange,
    );
    drawStopPassenger(
      stopX: stop1X,
      waitOffsetX: -24.0,
      walkStartT: 0.24,
      walkEndT: 0.37,
      jacketColor: const Color(0xFF172F36),
      packColor: RsColors.iceBlue,
    );

    // Stop 2 passengers
    drawStopPassenger(
      stopX: stop2X,
      waitOffsetX: -12.0,
      walkStartT: 0.58,
      walkEndT: 0.70,
      jacketColor: RsColors.signalOrange,
      packColor: RsColors.volcanic,
    );
    drawStopPassenger(
      stopX: stop2X,
      waitOffsetX: -24.0,
      walkStartT: 0.66,
      walkEndT: 0.79,
      jacketColor: const Color(0xFF32805B),
      packColor: RsColors.signalOrange,
    );

    // 7. BOTTOM FOREGROUND LANE VEHICLE (Right -> Left)
    final fgCarX = w + 90 - (((t * 2.8 + 0.25) % 1.0) * (w + 200));
    _drawForegroundSedan(canvas, fgCarX, roadTop + 160, t * 2.8);
  }

  void _drawBusStopShelter(Canvas canvas, double x, double groundY,
      {String label = 'STOP'}) {
    // Shelter roof & posts on roadside shoulder
    final postPaint = Paint()
      ..color = RsColors.volcanic
      ..strokeWidth = 2.4;
    canvas.drawLine(Offset(x - 28, groundY - 34), Offset(x - 28, groundY), postPaint);
    canvas.drawLine(Offset(x + 8, groundY - 34), Offset(x + 8, groundY), postPaint);
    // Back glass panel
    canvas.drawRect(
      Rect.fromLTWH(x - 28, groundY - 30, 36, 20),
      Paint()..color = const Color(0xFFCBE6E8).withValues(alpha: 0.45),
    );
    // Bench
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 24, groundY - 10, 28, 3.5), const Radius.circular(1.5)),
      Paint()..color = RsColors.signalOrange,
    );
    // Shelter slanted roof
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 34, groundY - 38, 48, 6), const Radius.circular(3)),
      Paint()..color = RsColors.volcanic,
    );
    // Tall Bus Stop Sign Pole
    canvas.drawLine(Offset(x + 18, groundY - 46), Offset(x + 18, groundY), postPaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 10, groundY - 48, 18, 12), const Radius.circular(3)),
      Paint()..color = RsColors.signalOrange,
    );
    final stopTp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          fontSize: 6.0,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    stopTp.paint(canvas, Offset(x + 19 - stopTp.width / 2, groundY - 45.5));
  }

  void _drawBoardingPassenger(
    Canvas canvas,
    double x,
    double footY,
    double walkFrac, {
    Color jacketColor = const Color(0xFF2B6068),
    Color packColor = RsColors.signalOrange,
  }) {
    // Subtle ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, footY), width: 14, height: 4),
      Paint()..color = const Color(0xFF0A1418).withValues(alpha: 0.35),
    );
    // Legs (animated stride when walking)
    final stride = walkFrac > 0.0 && walkFrac < 1.0
        ? math.sin(walkFrac * math.pi * 8) * 3.5
        : 0.0;
    final legPaint = Paint()
      ..color = RsColors.volcanic
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x - 1.5, footY - 9), Offset(x - 2.5 - stride, footY), legPaint);
    canvas.drawLine(Offset(x + 1.5, footY - 9), Offset(x + 2.5 + stride, footY), legPaint);
    // Signal Orange Backpack
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 6.5, footY - 21, 5, 10), const Radius.circular(2)),
      Paint()..color = packColor,
    );
    // Torso / Jacket
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 4, footY - 22, 8, 13), const Radius.circular(3)),
      Paint()..color = jacketColor,
    );
    // Head & Hair
    canvas.drawCircle(
        Offset(x, footY - 26.5), 4.0, Paint()..color = const Color(0xFFF2C6A0));
    canvas.drawArc(
      Rect.fromCircle(center: Offset(x, footY - 27), radius: 4.1),
      math.pi * 0.9,
      math.pi * 1.15,
      true,
      Paint()..color = RsColors.volcanic,
    );
    // Small Travel Suitcase
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 5, footY - 10, 7, 9.5), const Radius.circular(1.8)),
      Paint()..color = RsColors.signalOrange,
    );
  }

  void _drawWheel(Canvas canvas, Offset center, double radius, double angle,
      {Color hubColor = RsColors.signalOrange}) {
    canvas.drawCircle(center, radius, Paint()..color = RsColors.volcanic);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.22,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final spoke = Paint()
      ..color = RsColors.iceBlue
      ..strokeWidth = radius * 0.14;
    canvas.drawLine(
        Offset(-radius * 0.65, 0), Offset(radius * 0.65, 0), spoke);
    canvas.drawLine(
        Offset(0, -radius * 0.65), Offset(0, radius * 0.65), spoke);
    canvas.restore();
    canvas.drawCircle(center, radius * 0.28, Paint()..color = hubColor);
  }

  void _drawOncomingSuv(Canvas canvas, double x, double groundY, double t) {
    final top = groundY - 26;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x + 34, groundY + 1), width: 64, height: 5),
      Paint()..color = const Color(0xFF0A1418).withValues(alpha: 0.4),
    );
    // Headlight beam facing left
    final beam = Path()
      ..moveTo(x, top + 16)
      ..lineTo(x - 18, top + 11)
      ..lineTo(x - 18, top + 22)
      ..lineTo(x, top + 20)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = const Color(0xFFFFF2B8).withValues(alpha: 0.6),
    );
    // Body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, top + 6, 68, 17),
        const Radius.circular(5),
      ),
      Paint()..color = const Color(0xFFD7E6E8),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 12, top, 44, 10),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFD7E6E8),
    );
    // Windows
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 15, top + 2, 16, 7),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF274750),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 34, top + 2, 18, 7),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF274750),
    );
    final angle = -t * math.pi * 14;
    _drawWheel(canvas, Offset(x + 15, groundY - 3), 5.2, angle,
        hubColor: RsColors.iceBlue);
    _drawWheel(canvas, Offset(x + 53, groundY - 3), 5.2, angle,
        hubColor: RsColors.iceBlue);
  }

  void _drawOncomingMicrobus(
      Canvas canvas, double x, double groundY, double t) {
    final top = groundY - 28;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x + 40, groundY + 1), width: 76, height: 5),
      Paint()..color = const Color(0xFF0A1418).withValues(alpha: 0.4),
    );
    final beam = Path()
      ..moveTo(x, top + 18)
      ..lineTo(x - 18, top + 13)
      ..lineTo(x - 18, top + 24)
      ..lineTo(x, top + 22)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = const Color(0xFFFFF2B8).withValues(alpha: 0.6),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, top, 80, 24),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 2, top + 14, 76, 3.5),
      Paint()..color = const Color(0xFF4D96A0),
    );
    for (var i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 6 + i * 18.0, top + 4, 14, 8),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF274750),
      );
    }
    final angle = -t * math.pi * 14;
    _drawWheel(canvas, Offset(x + 17, groundY - 3), 5.2, angle,
        hubColor: RsColors.iceBlue);
    _drawWheel(canvas, Offset(x + 63, groundY - 3), 5.2, angle,
        hubColor: RsColors.iceBlue);
  }

  void _drawForegroundSedan(
      Canvas canvas, double x, double groundY, double t) {
    final top = groundY - 30;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(x + 42, groundY + 1), width: 82, height: 6),
      Paint()..color = const Color(0xFF081014).withValues(alpha: 0.5),
    );
    final beam = Path()
      ..moveTo(x, top + 19)
      ..lineTo(x - 22, top + 13)
      ..lineTo(x - 22, top + 26)
      ..lineTo(x, top + 23)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = const Color(0xFFFFF2B8).withValues(alpha: 0.65),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, top + 8, 84, 18),
        const Radius.circular(6),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 16, top, 46, 12),
        const Radius.circular(5),
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(
      Rect.fromLTWH(x + 3, top + 18, 78, 3),
      Paint()..color = RsColors.signalOrange,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 19, top + 3, 18, 7),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF274750),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x + 41, top + 3, 18, 7),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF274750),
    );
    final angle = -t * math.pi * 16;
    _drawWheel(canvas, Offset(x + 18, groundY - 3), 6.0, angle);
    _drawWheel(canvas, Offset(x + 66, groundY - 3), 6.0, angle);
  }

  void _drawStandardEtiketCoach(
    Canvas canvas,
    double centerX,
    double groundY,
    double wheelSpin, {
    double doorOpen = 0.0,
    int occupiedWindows = 5,
  }) {
    const coachW = 248.0;
    const coachH = 74.0;
    final left = centerX - coachW / 2;
    final top = groundY - coachH;

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, groundY + 1),
        width: coachW * 0.92,
        height: 8,
      ),
      Paint()..color = const Color(0xFF0A1418).withValues(alpha: 0.5),
    );

    // Roof AC Pod & Luggage Carrier
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 26, top - 6, 44, 7),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFFCBE6E8),
    );
    canvas.drawLine(
      Offset(left + 80, top - 2),
      Offset(left + 164, top - 2),
      Paint()
        ..color = RsColors.volcanic
        ..strokeWidth = 2.2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 86, top - 12, 24, 10),
        const Radius.circular(2.5),
      ),
      Paint()..color = RsColors.signalOrange,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 114, top - 11, 24, 9),
        const Radius.circular(3.5),
      ),
      Paint()..color = const Color(0xFF4D96A0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 142, top - 11.5, 16, 9.5),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF1D353B),
    );

    // Main Standard Coach Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, coachW, coachH - 8),
      const Radius.circular(12),
    );
    canvas.drawRRect(bodyRect, Paint()..color = RsColors.volcanic);

    // Lower Glacier-Ice Skirt
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top + 44, coachW, 22),
        bottomLeft: const Radius.circular(12),
        bottomRight: const Radius.circular(12),
      ),
      Paint()..color = const Color(0xFFCBE6E8),
    );

    // Signal Orange Swoosh Stripe
    canvas.drawRect(
      Rect.fromLTWH(left, top + 39, coachW, 5.5),
      Paint()..color = RsColors.signalOrange,
    );

    // Under-floor Luggage Doors
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 72, top + 47, 94, 15),
        const Radius.circular(2.5),
      ),
      Paint()..color = const Color(0xFFB2D3D7),
    );
    final doorLine = Paint()
      ..color = const Color(0xFF5D8C93)
      ..strokeWidth = 1.1;
    canvas.drawLine(
        Offset(left + 103, top + 47), Offset(left + 103, top + 62), doorLine);
    canvas.drawLine(
        Offset(left + 135, top + 47), Offset(left + 135, top + 62), doorLine);

    // 5 Large Coach Windows + Passengers
    final winPaint = Paint()..color = const Color(0xFFDFF1F3);
    final passDark = Paint()..color = const Color(0xFF1D353B);
    final passOrange = Paint()..color = RsColors.signalOrange;

    for (var i = 0; i < 5; i++) {
      final wx = left + 10 + i * 33.0;
      final wy = top + 8;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(wx, wy, 29, 25),
          const Radius.circular(3.5),
        ),
        winPaint,
      );
      if (i < occupiedWindows) {
        final pPaint = (i == 1 || i == 4) ? passOrange : passDark;
        canvas.drawCircle(Offset(wx + 14.5, wy + 10), 3.3, pPaint);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx + 8, wy + 14.5, 13, 10.5),
            const Radius.circular(3),
          ),
          pPaint,
        );
      }
    }

    // Folding Front Passenger Door (slides open during boarding)
    if (doorOpen > 0.05) {
      // Warm interior cabin doorway & steps
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + 177, top + 8, 19, 53),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFFFE7A8),
      );
      final stepPaint = Paint()..color = const Color(0xFFB59449);
      canvas.drawRect(Rect.fromLTWH(left + 178, top + 46, 17, 3), stepPaint);
      canvas.drawRect(Rect.fromLTWH(left + 178, top + 53, 17, 3), stepPaint);
    }
    final doorWidth = 19.0 * (1.0 - doorOpen * 0.78);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 177, top + 8, doorWidth, 53),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF1A3239),
    );
    if (doorWidth > 8.0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(left + 179.5, top + 10.5, (doorWidth - 6).clamp(2.0, 6.5), 25),
          const Radius.circular(1.5),
        ),
        winPaint,
      );
    }

    // Sloped Front Windshield + Destination LED + Driver + Wiper
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(left + 201, top + 6, 40, 29),
        topRight: const Radius.circular(10),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.96),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 204, top + 8, 25, 5.5),
        const Radius.circular(1.5),
      ),
      Paint()..color = RsColors.volcanic,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 207, top + 10, 19, 1.8),
        const Radius.circular(1),
      ),
      Paint()..color = RsColors.signalOrange,
    );
    canvas.drawCircle(Offset(left + 216, top + 22), 3.6, Paint()..color = RsColors.volcanic);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 209.5, top + 26.5, 13, 8.5),
        const Radius.circular(2.5),
      ),
      Paint()..color = RsColors.volcanic,
    );

    // Tall Side-View Mirror
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + coachW - 1, top + 10, 5.5, 13),
        const Radius.circular(2),
      ),
      Paint()..color = RsColors.volcanic,
    );

    // Taillight & Headlight Beam
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left - 1, top + 46, 4, 9),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFE5484D),
    );
    final beam = Path()
      ..moveTo(left + coachW, top + 48)
      ..lineTo(left + coachW + 34, top + 38)
      ..lineTo(left + coachW + 34, top + 60)
      ..lineTo(left + coachW, top + 56)
      ..close();
    canvas.drawPath(
      beam,
      Paint()..color = const Color(0xFFFFE49E).withValues(alpha: 0.65),
    );

    // Wheel Arches & Rotating Alloy Wheels
    final wheelAngle = wheelSpin;
    for (final cx in [left + 44, left + 204]) {
      canvas.drawCircle(
        Offset(cx, groundY - 7),
        14.5,
        Paint()..color = const Color(0xFF0B171A),
      );
      _drawWheel(canvas, Offset(cx, groundY - 7), 12.0, wheelAngle);
    }
  }

  @override
  bool shouldRepaint(covariant _NepalHighwayScenePainter oldDelegate) =>
      oldDelegate.t != t;
}
