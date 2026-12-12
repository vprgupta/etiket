import 'dart:async';
import 'dart:math' as math;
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
      duration: const Duration(milliseconds: 4200),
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
              Color(0xFF96CBD3),
              Color(0xFFC4E4E8),
              Color(0xFFE7F3F4),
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
                            colors: [Colors.transparent, Color(0xFF4B8A92)],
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
                            colors: [Color(0xFF4B8A92), Colors.transparent],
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
                  color: Color(0xFF476266),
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

    // 5. FAR LANE ONCOMING VEHICLES (Right -> Left)
    final oncoming1X = w + 80 - ((t * 1.4) % 1.0) * (w + 180);
    _drawOncomingSuv(canvas, oncoming1X, roadTop + 34, t);

    final oncoming2X = w + 80 - (((t * 1.4 + 0.5) % 1.0) * (w + 180));
    _drawOncomingMicrobus(canvas, oncoming2X, roadTop + 34, t);

    // 6. MIDDLE LANE: BIG STANDARD ETIKET HIGHWAY COACH (Left -> Right)
    final busCenterX = w * 0.5 + math.sin(t * math.pi * 2) * (w * 0.14);
    final bobY = math.sin(t * math.pi * 16) * 1.1;
    _drawStandardEtiketCoach(canvas, busCenterX, roadTop + 114 + bobY, t);

    // 7. BOTTOM FOREGROUND LANE VEHICLE (Right -> Left)
    final fgCarX = w + 90 - (((t * 1.6 + 0.25) % 1.0) * (w + 200));
    _drawForegroundSedan(canvas, fgCarX, roadTop + 160, t);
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
      Canvas canvas, double centerX, double groundY, double t) {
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
      if (i < 4) {
        final pPaint = (i == 1) ? passOrange : passDark;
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

    // Folding Front Passenger Door
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 177, top + 8, 19, 53),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF1A3239),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 179.5, top + 10.5, 6.5, 25),
        const Radius.circular(1.5),
      ),
      winPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left + 187.5, top + 10.5, 6.5, 25),
        const Radius.circular(1.5),
      ),
      winPaint,
    );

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
    final wheelAngle = t * math.pi * 12;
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
