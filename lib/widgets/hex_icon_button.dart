import 'package:flutter/material.dart';

/// Bouton hexagonal avec le badge rond et l'icone hexagone 3D (viseur).
class HexIconButton extends StatefulWidget {
  final String title;
  final String subtitle;
  final Color color;
  final Color? shadowColor;
  final IconData? icon;
  final bool locked;
  final VoidCallback onTap;

  const HexIconButton({
    super.key,
    required this.title,
    required this.subtitle,
    required this.color,
    this.shadowColor,
    this.icon,
    this.locked = false,
    required this.onTap,
  });

  @override
  State<HexIconButton> createState() => _HexIconButtonState();
}

class _HexIconButtonState extends State<HexIconButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  bool _hover = false;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 3));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth.isFinite ? box.maxWidth : 160.0;
      final h = w * 0.98;
      final d = w * 0.42;
      final k = w / 160;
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
            child: AnimatedScale(
              scale: _hover ? 1.04 : 1.0,
              duration: const Duration(milliseconds: 220),
              child: AnimatedSlide(
                offset: Offset(0, _hover ? -0.03 : 0.0),
                duration: const Duration(milliseconds: 220),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: Size(w, h),
                        painter: _HexBgPainter(widget.color),
                      ),
                      if (widget.locked)
                        Positioned(
                          top: h * 0.12,
                          right: w * 0.22,
                          child: Icon(Icons.lock,
                              size: 14 * k, color: const Color(0xFFFFB74D)),
                        ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: w * 0.2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _c,
                              builder: (context, _) {
                                final glow =
                                    _hover ? 110 : (40 + (_c.value * 40).round());
                                return Container(
                                  width: d,
                                  height: d,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: RadialGradient(
                                      center: const Alignment(0, -0.1),
                                      radius: 0.75,
                                      colors: [
                                        widget.color.withAlpha(56),
                                        const Color(0xD9062620),
                                        const Color(0xF5041612),
                                      ],
                                      stops: const [0.0, 0.6, 1.0],
                                    ),
                                    border: Border.all(
                                        color: widget.color.withAlpha(40)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xA6000000),
                                        blurRadius: 22 * k,
                                        offset: Offset(0, 9 * k),
                                      ),
                                      BoxShadow(
                                        color: widget.color.withAlpha(glow),
                                        blurRadius: 20 * k,
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: widget.icon != null
                                        ? Icon(
                                            widget.icon,
                                            size: d * 0.52,
                                            color: widget.color,
                                            shadows: [
                                              Shadow(
                                                  color: widget.color.withAlpha(150),
                                                  blurRadius: 10),
                                            ],
                                          )
                                        : CustomPaint(
                                            size: Size(d * 0.53, d * 0.53),
                                            painter: _HexIconPainter(
                                                widget.color,
                                                widget.shadowColor ??
                                                    (Color.lerp(widget.color,
                                                            Colors.black, 0.45) ??
                                                        widget.color),
                                                _hover),
                                          ),
                                  ),
                                );
                              },
                            ),
                            SizedBox(height: 7 * k),
                            Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15 * k,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                              ),
                            ),
                            SizedBox(height: 3 * k),
                            Text(
                              widget.subtitle,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: _hover
                                    ? widget.color
                                    : const Color(0xFF8FA6B8),
                                fontSize: 11.5 * k,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _HexBgPainter extends CustomPainter {
  final Color color;
  const _HexBgPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final p = Path()
      ..moveTo(w * 0.25, 0)
      ..lineTo(w * 0.75, 0)
      ..lineTo(w, h * 0.5)
      ..lineTo(w * 0.75, h)
      ..lineTo(w * 0.25, h)
      ..lineTo(0, h * 0.5)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0x14000000));
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withAlpha(34),
    );
  }

  @override
  bool shouldRepaint(covariant _HexBgPainter old) => old.color != color;
}

class _HexIconPainter extends CustomPainter {
  final Color color;
  final Color shadow;
  final bool hover;
  const _HexIconPainter(this.color, this.shadow, this.hover);

  void _shape(Canvas canvas, Paint paint) {
    final corners = Path()
      ..moveTo(9, 19)
      ..lineTo(9, 11)
      ..cubicTo(9, 9.9, 9.9, 9, 11, 9)
      ..lineTo(19, 9)
      ..moveTo(45, 9)
      ..lineTo(53, 9)
      ..cubicTo(54.1, 9, 55, 9.9, 55, 11)
      ..lineTo(55, 19)
      ..moveTo(55, 45)
      ..lineTo(55, 53)
      ..cubicTo(55, 54.1, 54.1, 55, 53, 55)
      ..lineTo(45, 55)
      ..moveTo(19, 55)
      ..lineTo(11, 55)
      ..cubicTo(9.9, 55, 9, 54.1, 9, 53)
      ..lineTo(9, 45);
    canvas.drawPath(corners, paint);

    final hex = Path()
      ..moveTo(29, 16)
      ..lineTo(41, 23)
      ..lineTo(41, 37)
      ..lineTo(29, 44)
      ..lineTo(17, 37)
      ..lineTo(17, 23)
      ..close();
    canvas.drawPath(hex, paint);

    final depth = Path()
      ..moveTo(41, 23)
      ..lineTo(47, 27)
      ..moveTo(41, 37)
      ..lineTo(47, 41)
      ..moveTo(29, 44)
      ..lineTo(35, 48)
      ..moveTo(47, 27)
      ..lineTo(47, 41)
      ..lineTo(35, 48);
    canvas.drawPath(depth, paint);
  }

  Paint _p(Color c) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = c;

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 64;
    canvas.save();
    canvas.scale(k, k);

    _shape(canvas,
        _p(color.withAlpha(hover ? 190 : 115))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

    canvas.save();
    canvas.translate(0, 2);
    _shape(canvas, _p(shadow));
    canvas.restore();

    _shape(canvas, _p(color));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HexIconPainter old) =>
      old.color != color || old.shadow != shadow || old.hover != hover;
}
