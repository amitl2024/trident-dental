import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

/// Our own dental icons: one tooth, with a mark showing what the visit is for.
enum Glyph { check, pain, clean, root, filling, extract, clock, braces, crown, scan }

Glyph glyphOf(String visit) {
  final v = visit.toLowerCase();
  bool has(String s) => v.contains(s);
  if (has('brace')) return Glyph.braces;
  if (has('pain')) return Glyph.pain;
  if (has('clean') || has('scal') || has('whiten')) return Glyph.clean;
  if (has('root')) return Glyph.root;
  if (has('fill')) return Glyph.filling;
  if (has('extract')) return Glyph.extract;
  if (has('follow')) return Glyph.clock;
  if (has('crown') || has('denture')) return Glyph.crown;
  if (has('x-ray')) return Glyph.scan;
  return Glyph.check;
}

/// (background, foreground). Three kinds of visit: looking, cleaning and fittings, repairing a bad tooth.
(Color, Color) tintOf(Glyph g) => switch (g) {
      Glyph.check || Glyph.clock || Glyph.scan => (T.brandSoft, T.brand),
      Glyph.clean || Glyph.braces || Glyph.crown => (T.goodSoft, T.good),
      Glyph.pain || Glyph.filling || Glyph.root || Glyph.extract => (T.warnSoft, T.warn),
    };

/// Tooth outline in a 24 × 24 box.
Path toothPath() => Path()
  ..moveTo(12, 5.4)
  ..cubicTo(10.4, 4.4, 8.8, 3.4, 7, 3.4)
  ..cubicTo(4.4, 3.4, 3, 5.6, 3, 8.2)
  ..cubicTo(3, 10.9, 4.2, 12.5, 4.7, 15)
  ..cubicTo(5.1, 17.2, 5.4, 20.6, 7.3, 20.6)
  ..cubicTo(9.4, 20.6, 8.8, 15.4, 12, 15.4)
  ..cubicTo(15.2, 15.4, 14.6, 20.6, 16.7, 20.6)
  ..cubicTo(18.6, 20.6, 18.9, 17.2, 19.3, 15)
  ..cubicTo(19.8, 12.5, 21, 10.9, 21, 8.2)
  ..cubicTo(21, 5.6, 19.6, 3.4, 17, 3.4)
  ..cubicTo(15.2, 3.4, 13.6, 4.4, 12, 5.4)
  ..close();

void _mark(Canvas c, Glyph g, Color color, {double w = 1.6}) {
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  final fill = Paint()..color = color;
  switch (g) {
    case Glyph.check:
      c.drawPath(Path()..moveTo(8.7, 9.6)..lineTo(11.1, 12)..lineTo(15.4, 7.6), line);
    case Glyph.pain:
      c.drawPath(Path()..moveTo(13, 5.9)..lineTo(9.2, 10.6)..lineTo(11.7, 10.6)..lineTo(10.9, 14)..lineTo(14.9, 9)..lineTo(12.3, 9)..close(), fill);
    case Glyph.clean:
      c.drawPath(
          Path()
            ..moveTo(12, 6)
            ..quadraticBezierTo(12.4, 9.4, 15.6, 9.8)
            ..quadraticBezierTo(12.4, 10.2, 12, 13.6)
            ..quadraticBezierTo(11.6, 10.2, 8.4, 9.8)
            ..quadraticBezierTo(11.6, 9.4, 12, 6)
            ..close(),
          fill);
    case Glyph.root:
      c.drawPath(
          Path()
            ..moveTo(7.3, 17.4)
            ..cubicTo(7.3, 13, 8, 9, 12, 9)
            ..cubicTo(16, 9, 16.7, 13, 16.7, 17.4),
          line);
    case Glyph.filling:
      c.drawPath(Path()..addRRect(RRect.fromLTRBR(8.6, 7.4, 15.4, 11.8, const Radius.circular(2.2))), fill);
    case Glyph.extract:
      c.drawPath(Path()..moveTo(12, 13)..lineTo(12, 7.6)..moveTo(9.4, 9.8)..lineTo(12, 7.2)..lineTo(14.6, 9.8), line);
    case Glyph.clock:
      c.drawCircle(const Offset(12, 10), 3.6, line);
      c.drawPath(Path()..moveTo(12, 8.2)..lineTo(12, 10.1)..lineTo(13.3, 10.9), line..strokeWidth = w * 0.85);
    case Glyph.braces:
      c.drawLine(const Offset(0.8, 9.8), const Offset(23.2, 9.8), line);
      c.drawRRect(RRect.fromLTRBR(9, 7, 15, 12.6, const Radius.circular(1.4)), fill);
    case Glyph.crown:
      c.save();
      c.clipPath(toothPath());
      c.drawRect(const Rect.fromLTWH(0, 0, 24, 9.4), fill);
      c.restore();
    case Glyph.scan:
      c.drawLine(const Offset(0.8, 10), const Offset(23.2, 10), line);
  }
}

class _GlyphPainter extends CustomPainter {
  final Glyph g;
  final Color color;
  const _GlyphPainter(this.g, this.color);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 24);
    c.drawPath(
        toothPath(),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeJoin = StrokeJoin.round);
    _mark(c, g, color);
  }

  @override
  bool shouldRepaint(_GlyphPainter o) => o.g != g || o.color != color;
}

class VisitIcon extends StatelessWidget {
  final String visit;
  final double size;
  final Color? color;
  const VisitIcon(this.visit, {super.key, this.size = 24, this.color});
  @override
  Widget build(BuildContext context) {
    final g = glyphOf(visit);
    return CustomPaint(size: Size.square(size), painter: _GlyphPainter(g, color ?? tintOf(g).$2));
  }
}

/// The visit icon on its own coloured tile.
class VisitTile extends StatelessWidget {
  final String visit;
  final double size;
  const VisitTile(this.visit, {super.key, this.size = 48});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: tintOf(glyphOf(visit)).$1, borderRadius: BorderRadius.circular(size * 0.3)),
        child: VisitIcon(visit, size: size * 0.56),
      );
}

/// Any other icon on a tinted tile.
class IconTile extends StatelessWidget {
  final IconData icon;
  final Color bg, fg;
  final double size;
  const IconTile(this.icon, {super.key, this.bg = T.brandSoft, this.fg = T.brand, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * 0.3)),
        child: Icon(icon, size: size * 0.5, color: fg),
      );
}

/// The large glossy tooth on the main card. It wears the mark of the current treatment.
class BigTooth extends StatelessWidget {
  final String visit;
  final double size;
  const BigTooth(this.visit, {super.key, this.size = 120});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _BigToothPainter(glyphOf(visit)));
}

class _BigToothPainter extends CustomPainter {
  final Glyph g;
  const _BigToothPainter(this.g);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 24);
    c.translate(12, 12);
    c.rotate(pi / 18);
    c.translate(-12, -12);
    final tooth = toothPath();
    c.drawPath(
        tooth.shift(const Offset(0.4, 1.3)),
        Paint()
          ..color = const Color(0x40101C30)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.3));
    c.drawPath(
        tooth,
        Paint()
          ..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, Color(0xFFF3F6FA), Color(0xFFBCCBE0)], stops: [0, 0.5, 1])
              .createShader(const Rect.fromLTWH(3, 3, 18, 18)));
    // shade along the right edge, then a soft shine on the left cusp
    c.save();
    c.clipPath(tooth);
    c.drawPath(
        tooth.shift(const Offset(-1.5, -0.9)),
        Paint()
          ..color = const Color(0xCCFFFFFF)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.9));
    c.restore();
    c.drawPath(
        Path()
          ..moveTo(4.9, 9.2)
          ..cubicTo(4.7, 7, 5.6, 5.4, 7.2, 5.3),
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..strokeCap = StrokeCap.round);
    _mark(c, g, tintOf(g).$2, w: 1.1);
  }

  @override
  bool shouldRepaint(_BigToothPainter o) => o.g != g;
}

/// Flat tooth for the clinic mark.
class ToothPainter extends CustomPainter {
  final Color color;
  const ToothPainter({required this.color});
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width * 0.21, s.height * 0.21);
    c.scale(s.width * 0.58 / 24);
    c.drawPath(toothPath(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(ToothPainter o) => o.color != color;
}
