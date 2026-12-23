import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart' hide Text;
import '../theme/tokens.dart';
import 'ui.dart';

class SignatureController extends ChangeNotifier {
  final List<List<Offset>> strokes = [];
  Size size = Size.zero;
  bool get isEmpty => strokes.every((s) => s.length < 2);

  void begin(Offset o) {
    strokes.add([o]);
    notifyListeners();
  }

  void extend(Offset o) {
    strokes.last.add(o);
    notifyListeners();
  }

  void clear() {
    strokes.clear();
    notifyListeners();
  }

  Future<Uint8List?> toPng() async {
    if (isEmpty || size == Size.zero) return null;
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    _paintStrokes(c, strokes, const Color(0xFF16213E));
    final img = await rec.endRecording().toImage(size.width.ceil(), size.height.ceil());
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }
}

void _paintStrokes(Canvas c, List<List<Offset>> strokes, Color color) {
  final p = Paint()
    ..color = color
    ..strokeWidth = 3.2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  for (final s in strokes) {
    if (s.length < 2) continue;
    final path = Path()..moveTo(s.first.dx, s.first.dy);
    for (var i = 1; i < s.length - 1; i++) {
      final mid = Offset((s[i].dx + s[i + 1].dx) / 2, (s[i].dy + s[i + 1].dy) / 2);
      path.quadraticBezierTo(s[i].dx, s[i].dy, mid.dx, mid.dy);
    }
    path.lineTo(s.last.dx, s.last.dy);
    c.drawPath(path, p);
  }
}

class SignaturePad extends StatelessWidget {
  final SignatureController controller;
  final double height;
  const SignaturePad({super.key, required this.controller, this.height = 220});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: T.line, width: 1.4),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(builder: (c, cons) {
        controller.size = Size(cons.maxWidth, cons.maxHeight);
        return GestureDetector(
          onPanStart: (d) => controller.begin(d.localPosition),
          onPanUpdate: (d) => controller.extend(d.localPosition),
          child: ListenableBuilder(
            listenable: controller,
            builder: (_, __) => Stack(children: [
              // Guide line + hint
              Positioned(
                left: 28,
                right: 28,
                bottom: 52,
                child: Container(height: 1.4, color: T.line),
              ),
              const Positioned(left: 28, bottom: 60, child: Icon(Icons.close_rounded, color: T.inkFaint, size: 22)),
              if (controller.isEmpty)
                Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.draw_outlined, color: T.inkFaint, size: 30),
                    const SizedBox(height: 6),
                    Text('Sign here with finger', style: T.body(16, color: T.inkFaint, w: FontWeight.w500)),
                  ]),
                ),
              Positioned.fill(child: CustomPaint(painter: _Painter(controller.strokes))),
            ]),
          ),
        );
      }),
    );
  }
}

class _Painter extends CustomPainter {
  final List<List<Offset>> strokes;
  _Painter(this.strokes);
  @override
  void paint(Canvas canvas, Size size) => _paintStrokes(canvas, strokes, const Color(0xFF16213E));
  @override
  bool shouldRepaint(covariant _Painter old) => true;
}
