import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import '../data/lang.dart';
import '../data/store.dart';

/// Dissolves the whole screen from the old language to the new one. Words change length
/// between languages, so a picture of the old screen fades out over the new layout.
class LangFade extends StatefulWidget {
  final Widget child;
  const LangFade({super.key, required this.child});
  @override
  State<LangFade> createState() => _LangFadeState();
}

class _LangFadeState extends State<LangFade> with SingleTickerProviderStateMixin {
  final _screen = GlobalKey();
  late final AnimationController _fade;
  late final CurvedAnimation _ease;
  late final Store _store;
  late Lang _lang;
  ui.Image? _old;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 380))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(_drop);
      });
    _ease = CurvedAnimation(parent: _fade, curve: Curves.easeInOutCubic);
    _store = context.read<Store>()..addListener(_changed);
    _lang = _store.lang;
  }

  /// Runs before anything rebuilds, so the screen still shows the old language.
  void _changed() {
    if (_store.lang == _lang) return;
    _lang = _store.lang;
    if (MediaQuery.disableAnimationsOf(context)) return;
    final box = _screen.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (box == null) return;
    final shot = box.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    setState(() {
      _drop();
      _old = shot;
    });
    _fade.forward(from: 0);
  }

  void _drop() {
    _old?.dispose();
    _old = null;
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    _ease.dispose();
    _fade.dispose();
    _drop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        key: _screen,
        child: Stack(fit: StackFit.expand, children: [
          widget.child,
          if (_old != null)
            IgnorePointer(
              child: FadeTransition(
                opacity: ReverseAnimation(_ease),
                child: RawImage(image: _old, fit: BoxFit.fill),
              ),
            ),
        ]),
      );
}
