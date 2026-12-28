import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Textes du bouton dans les 10 langues de ChessMeta.
class VariantTexts {
  static const Map<String, List<String>> _t = {
    'en': ['New Chess Variant', 'Play now'],
    'it': ['Nuova variante di scacchi', 'Gioca ora'],
    'pt': ['Nova variante de xadrez', 'Jogar agora'],
    'fr': ['Nouvelle variante d\'échecs', 'Jouer maintenant'],
    'es': ['Nueva variante de ajedrez', 'Jugar ahora'],
    'de': ['Neue Schachvariante', 'Jetzt spielen'],
    'zh': ['全新国际象棋变体', '立即游玩'],
    'ar': ['نسخة جديدة من الشطرنج', 'العب الآن'],
    'vi': ['Biến thể cờ vua mới', 'Chơi ngay'],
    'ja': ['新しいチェスのバリアント', '今すぐプレイ'],
    'ko': ['새로운 체스 변형', '지금 플레이'],
    'ht': ['Nouvo varyant echèk', 'Jwe kounye a'],
  };

  static String title(String lang) => (_t[lang] ?? _t['en']!)[0];
  static String sub(String lang) => (_t[lang] ?? _t['en']!)[1];
}

class VariantButton extends StatefulWidget {
  final String lang;
  final VoidCallback onTap;
  const VariantButton({super.key, required this.lang, required this.onTap});

  @override
  State<VariantButton> createState() => _VariantButtonState();
}

class _VariantButtonState extends State<VariantButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _hover = false;
  bool _down = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 34));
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
    final title = VariantTexts.title(widget.lang);
    final sub = VariantTexts.sub(widget.lang);
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth.isFinite ? box.maxWidth : 160.0;
      final h = w * 174 / 156;
      final s = w / 156;
      final depth = 7 * s;
      return Semantics(
        button: true,
        label: title,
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
                final t = _c.value * 34.0;
                final float = (_wave(t, 3.4) + 1) / 2;
                final pulse = (_wave(t, 2.4) + 1) / 2;
                final sheen = _loop(t, 4.2);
                final ring = _loop(t, 8.0);
                final rock = _wave(t, 3.0);
                final dy = _hover ? -5.0 * s : -5.0 * s * float;
                final scale = _down ? 0.98 : (_hover ? 1.05 : 1.0);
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
                            painter: _VHexPainter(
                                pulse: pulse, sheen: sheen, hover: _hover, s: s),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: 0,
                            height: h - depth,
                            child: Padding(
                              padding: EdgeInsets.symmetric(horizontal: 22 * s),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 54 * s,
                                    height: 54 * s,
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
                                                Color.fromRGBO(255, 213, 79, 0.32),
                                                Color.fromRGBO(0, 180, 100, 0.16),
                                                Color.fromRGBO(0, 180, 100, 0.0),
                                              ],
                                              stops: [0.0, 0.7, 1.0],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color.fromRGBO(
                                                    110, 255, 178, 0.3),
                                                blurRadius: 16 * s,
                                              ),
                                            ],
                                          ),
                                        ),
                                        Positioned.fill(
                                          child: Padding(
                                            padding: EdgeInsets.all(2 * s),
                                            child: Transform.rotate(
                                              angle: 2 * math.pi * ring,
                                              child: CustomPaint(
                                                  painter: _VRingPainter(s)),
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
                                            offset: Offset(0, -2 * s * float),
                                            child: CustomPaint(
                                              size: Size(34 * s, 34 * s),
                                              painter: const _CrownPainter(),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 8 * s),
                                  Text(
                                    title,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13.5 * s,
                                      fontWeight: FontWeight.w700,
                                      height: 1.2,
                                      shadows: const [
                                        Shadow(
                                            color: Color.fromRGBO(255, 213, 79, 0.4),
                                            blurRadius: 8),
                                      ],
                                    ),
                                  ),
                                  SizedBox(height: 3 * s),
                                  Text(
                                    sub,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: _hover
                                          ? const Color(0xFFFFD54F)
                                          : const Color(0xFF9BB3C4),
                                      fontSize: 11 * s,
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

class _VHexPainter extends CustomPainter {
  final double pulse;
  final double sheen;
  final double s;
  final bool hover;
  const _VHexPainter({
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
    final depth = 7 * s;
    final w = size.width;
    final hh = size.height - depth;
    final top = _hex(w, hh, 0);

    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * s
        ..color = Color.fromRGBO(
            255, 213, 79, hover ? 0.55 : 0.22 + 0.15 * pulse)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, (hover ? 13 : 8) * s),
    );

    canvas.drawPath(
      _hex(w, hh, depth),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB8860B), Color(0xFF00E676), Color(0xFF004D2B)],
          stops: [0.0, 0.6, 1.0],
        ).createShader(Rect.fromLTWH(0, depth, w, hh)),
    );

    canvas.drawPath(
      top,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -0.32),
          radius: 0.85,
          colors: [
            Color.fromRGBO(255, 213, 79, 0.2),
            Color.fromRGBO(0, 230, 118, 0.16),
            Color.fromRGBO(10, 22, 34, 0.96),
            Color(0xFF060E17),
          ],
          stops: [0.0, 0.35, 0.68, 1.0],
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
            Color.fromRGBO(255, 243, 176, 0.0),
            Color.fromRGBO(255, 243, 176, 0.22),
            Color.fromRGBO(255, 243, 176, 0.0),
          ]).createShader(band),
      );
      canvas.restore();
    }

    final op = 0.65 + 0.35 * pulse;
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, 2.5 * s)
        ..strokeJoin = StrokeJoin.round
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(255, 213, 79, op),
            Color.fromRGBO(110, 255, 178, op),
            Color.fromRGBO(0, 230, 118, op),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, hh)),
    );
  }

  @override
  bool shouldRepaint(covariant _VHexPainter old) => true;
}

class _VRingPainter extends CustomPainter {
  final double s;
  const _VRingPainter(this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2 - 1;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, 1.8 * s)
      ..color = const Color.fromRGBO(255, 213, 79, 0.7);
    const n = 20;
    for (var i = 0; i != n; i++) {
      canvas.drawArc(
          rect, i * 2 * math.pi / n, 2 * math.pi / n * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _VRingPainter old) => old.s != s;
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 64;
    canvas.save();
    canvas.scale(k, k);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(32, 50), width: 36, height: 8),
      Paint()
        ..color = const Color(0xFF03241D)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );

    final base = Path()
      ..moveTo(14, 46)
      ..cubicTo(14, 50, 50, 50, 50, 46)
      ..lineTo(48, 42)
      ..cubicTo(48, 45, 16, 45, 16, 42)
      ..close();
    canvas.drawPath(
      base,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF00796B), Color(0xFFFFD54F), Color(0xFF004D40)],
        ).createShader(const Rect.fromLTWH(14, 42, 36, 8)),
    );

    final body = Path()
      ..moveTo(16, 42)
      ..lineTo(11, 22)
      ..lineTo(23, 30)
      ..lineTo(32, 15)
      ..lineTo(41, 30)
      ..lineTo(53, 22)
      ..lineTo(48, 42)
      ..close();
    canvas.drawPath(
      body.shift(const Offset(0, 3)),
      Paint()
        ..color = const Color.fromRGBO(0, 0, 0, 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-0.8, -1.0),
          end: Alignment(0.8, 1.0),
          colors: [
            Color(0xFFFFF3B0),
            Color(0xFFFFD54F),
            Color(0xFF6EFFB2),
            Color(0xFF00C853),
          ],
          stops: [0.0, 0.45, 0.85, 1.0],
        ).createShader(const Rect.fromLTWH(11, 15, 42, 27)),
    );

    final jewel = Paint()..color = Colors.white;
    canvas.drawCircle(const Offset(11, 20), 2.6, jewel);
    canvas.drawCircle(const Offset(32, 13), 3.2, jewel);
    canvas.drawCircle(const Offset(53, 20), 2.6, jewel);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CrownPainter old) => false;
}
