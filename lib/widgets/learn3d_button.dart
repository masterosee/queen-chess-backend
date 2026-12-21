import 'dart:math' as math;
import 'package:flutter/material.dart';

class Learn3DButton extends StatefulWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const Learn3DButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  State<Learn3DButton> createState() => _Learn3DButtonState();
}

class _Learn3DButtonState extends State<Learn3DButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _hover = false;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 36));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double _wave(double t, double period) => math.sin(2 * math.pi * t / period);
  double _loop(double t, double period) => (t % period) / period;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth.isFinite ? box.maxWidth : 160.0;
      final h = w * 238 / 215;
      final s = w / 215;
      final depth = 9 * s;
      return Semantics(
        button: true,
        label: widget.title,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            onTapDown: (_) => setState(() => _down = true),
            onTapUp: (_) => setState(() => _down = false),
            onTapCancel: () => setState(() => _down = false),
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value * 36.0;
                final float = (_wave(t, 3.6) + 1) / 2;
                final pulse = (_wave(t, 2.4) + 1) / 2;
                final sheen = _loop(t, 4.5);
                final ring = _loop(t, 9.0);
                final rock = _wave(t, 3.6);
                final dy = _hover ? -6.0 * s : -6.0 * s * float;
                final scale = _down ? 0.99 : (_hover ? 1.03 : 1.0);
                return Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(
                    scale: scale,
                    child: SizedBox(
                      width: w,
                      height: h,
                      child: Stack(
                        children: [
                          CustomPaint(
                            size: Size(w, h),
                            painter: _HexPainter(
                                pulse: pulse, sheen: sheen, hover: _hover, s: s),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            height: h - depth,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 26 * s),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 82 * s,
                                    height: 82 * s,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: const RadialGradient(
                                              center: Alignment(-0.3, -0.4),
                                              radius: 0.9,
                                              colors: [
                                                Color.fromRGBO(0, 255, 136, 0.38),
                                                Color.fromRGBO(0, 120, 68, 0.18),
                                                Color.fromRGBO(0, 120, 68, 0.0),
                                              ],
                                              stops: [0.0, 0.7, 1.0],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color.fromRGBO(
                                                    0, 255, 136, 0.28),
                                                blurRadius: 22 * s,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned.fill(
                                          child: Padding(
                                            padding: EdgeInsets.all(3 * s),
                                            child: Transform.rotate(
                                              angle: 2 * math.pi * ring,
                                              child: CustomPaint(
                                                  painter: _RingPainter(s)),
                                            ),
                                          ),
                                        ),
                                        Transform(
                                          alignment: Alignment.center,
                                          transform: Matrix4.identity()
                                            ..setEntry(3, 2, 0.002)
                                            ..rotateY(rock * 0.17 +
                                                (_hover ? 0.38 : 0.0)),
                                          child: Transform.translate(
                                            offset: Offset(0, -3 * s * float),
                                            child: CustomPaint(
                                              size: Size(54 * s, 54 * s),
                                              painter: const _KnightPainter(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 8 * s),
                                  Text(
                                    widget.title,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 18 * s,
                                      fontWeight: FontWeight.w700,
                                      height: 1.15,
                                      shadows: const [
                                        Shadow(
                                            color: Color.fromRGBO(0, 255, 136, 0.45),
                                            blurRadius: 10),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 4 * s),
                                  Text(
                                    widget.subtitle,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _hover
                                          ? const Color(0xFF6EFFB2)
                                          : const Color(0xFF8FA6B8),
                                      fontSize: 13 * s,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
    });
  }
}

class _HexPainter extends CustomPainter {
  final double pulse;
  final double sheen;
  final double s;
  final bool hover;
  const _HexPainter({
    required this.pulse,
    required this.sheen,
    required this.hover,
    required this.s,
  });

  Path _hex(double w, double h, double dy) => Path()
    ..moveTo(w * 0.5, dy)
    ..lineTo(w, h * 0.25 + dy)
    ..lineTo(w, h * 0.75 + dy)
    ..lineTo(w * 0.5, h + dy)
    ..lineTo(0, h * 0.75 + dy)
    ..lineTo(0, h * 0.25 + dy)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final depth = 9 * s;
    final w = size.width;
    final hh = size.height - depth;
    final top = _hex(w, hh, 0);

    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6 * s
        ..color = Color.fromRGBO(0, 255, 136, hover ? 0.6 : 0.25 + 0.15 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, (hover ? 14 : 9) * s),
    );

    canvas.drawPath(
      _hex(w, hh, depth),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF007A43), Color(0xFF00FF88), Color(0xFF004D2B)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(Rect.fromLTWH(0, depth, w, hh)),
    );

    canvas.drawPath(
      top,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.32),
          radius: 0.8,
          colors: [
            Color.fromRGBO(0, 255, 136, 0.22),
            Color.fromRGBO(12, 24, 36, 0.96),
            Color(0xFF071019),
          ],
          stops: [0.0, 0.62, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, hh)),
    );

    final p = (sheen - 0.65) / 0.35;
    if (p > 0 && p < 1) {
      canvas.save();
      canvas.clipPath(top);
      canvas.translate(-0.4 * w + p * 1.6 * w, 0);
      canvas.rotate(0.436);
      final band = Rect.fromLTWH(0, -hh * 0.5, w * 0.35, hh * 2);
      canvas.drawRect(
        band,
        Paint()
          ..shader = const LinearGradient(colors: [
            Color.fromRGBO(110, 255, 178, 0.0),
            Color.fromRGBO(110, 255, 178, 0.22),
            Color.fromRGBO(110, 255, 178, 0.0),
          ]).createShader(band),
      );
      canvas.restore();
    }

    final op = 0.65 + 0.35 * pulse;
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, 3 * s)
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(110, 255, 178, op),
            Color.fromRGBO(0, 230, 118, op),
            Color.fromRGBO(0, 176, 255, op),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, hh)),
    );
  }

  @override
  bool shouldRepaint(covariant _HexPainter old) => true;
}

class _RingPainter extends CustomPainter {
  final double s;
  const _RingPainter(this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2 - 1;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, 2.2 * s)
      ..color = const Color.fromRGBO(110, 255, 178, 0.65);
    const n = 24;
    for (var i = 0; i != n; i++) {
      canvas.drawArc(
          rect, i * 2 * math.pi / n, 2 * math.pi / n * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.s != s;
}

class _KnightPainter extends CustomPainter {
  const _KnightPainter();

  Path _body() => Path()
    ..moveTo(31, 75)
    ..cubicTo(31, 61, 39, 52, 46, 46)
    ..cubicTo(40, 45, 31, 48, 25, 45)
    ..cubicTo(21, 43, 21, 37, 25, 33)
    ..lineTo(37, 22)
    ..lineTo(35, 12)
    ..lineTo(45, 18)
    ..cubicTo(51, 16, 59, 18, 64, 24)
    ..cubicTo(71, 33, 72, 51, 66, 75)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 100;
    canvas.save();
    canvas.scale(k, k);
    final body = _body();

    canvas.drawPath(
      body.shift(const Offset(0, 5)),
      Paint()
        ..color = const Color.fromRGBO(0, 0, 0, 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color.fromRGBO(0, 255, 136, 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 85), width: 52, height: 14),
      Paint()..color = const Color(0xFF03241D),
    );
    final pedestal = Path()
      ..moveTo(24, 81)
      ..cubicTo(24, 86, 76, 86, 76, 81)
      ..lineTo(73, 75)
      ..cubicTo(73, 79, 27, 79, 27, 75)
      ..close();
    canvas.drawPath(
      pedestal,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            Color(0xFF00695C),
            Color(0xFF6EFFB2),
            Color(0xFF00E676),
            Color(0xFF004D40),
          ],
          stops: [0.0, 0.35, 0.7, 1.0],
        ).createShader(const Rect.fromLTWH(24, 75, 52, 11)),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(50, 75), width: 46, height: 11),
      Paint()..color = const Color.fromRGBO(128, 255, 189, 0.85),
    );

    final back = Path()
      ..moveTo(63, 23)
      ..cubicTo(73, 33, 76, 50, 69, 75)
      ..lineTo(54, 75)
      ..cubicTo(58, 58, 56, 44, 50, 36)
      ..close();
    canvas.drawPath(
      back,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF00C853), Color(0xFF042F26)],
        ).createShader(const Rect.fromLTWH(50, 23, 26, 52)),
    );

    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.7, -0.8),
          end: Alignment(0.7, 0.8),
          colors: [
            Color(0xFFFFFFFF),
            Color(0xFF6EFFB2),
            Color(0xFF00E676),
            Color(0xFF00796B),
          ],
          stops: [0.0, 0.4, 0.8, 1.0],
        ).createShader(const Rect.fromLTWH(21, 12, 51, 63)),
    );

    final hi = Path()
      ..moveTo(25, 34)
      ..lineTo(38, 23)
      ..lineTo(36, 14)
      ..lineTo(44, 19)
      ..cubicTo(41, 24, 34, 31, 27, 37)
      ..close();
    canvas.drawPath(
      hi,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.fromRGBO(255, 255, 255, 0.95),
            Color.fromRGBO(110, 255, 178, 0.1),
          ],
        ).createShader(const Rect.fromLTWH(25, 14, 19, 23)),
    );

    final cheek = Path()
      ..moveTo(46, 46)
      ..cubicTo(51, 42, 54, 35, 51, 29)
      ..cubicTo(57, 34, 59, 46, 53, 62)
      ..lineTo(44, 62)
      ..cubicTo(47, 54, 47, 49, 46, 46)
      ..close();
    canvas.drawPath(
        cheek, Paint()..color = const Color.fromRGBO(0, 77, 64, 0.35));

    canvas.save();
    canvas.translate(40, 27);
    canvas.rotate(-15 * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 4.6, height: 3),
      Paint()..color = const Color(0xFF041E18),
    );
    canvas.restore();
    canvas.drawCircle(
        const Offset(39.5, 26.6), 0.7, Paint()..color = Colors.white);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KnightPainter old) => false;
}
