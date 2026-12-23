import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:pasteboard/pasteboard.dart';
import '../theme/tokens.dart';
import 'ui.dart';

/// Click it, then Ctrl+V: pastes an X-ray copied from any other software.
/// Also has Paste and Choose-file buttons for touch screens.
class XrayDrop extends StatefulWidget {
  final ValueChanged<Uint8List> onImage;
  final bool compact;
  const XrayDrop({super.key, required this.onImage, this.compact = false});
  @override
  State<XrayDrop> createState() => _XrayDropState();
}

class _XrayDropState extends State<XrayDrop> {
  final focus = FocusNode();
  bool focused = false;
  String? msg;

  @override
  void dispose() {
    focus.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    Uint8List? img;
    try {
      img = await Pasteboard.image;
    } catch (_) {}
    if (!mounted) return;
    if (img == null || img.isEmpty) {
      setState(() => msg = 'No picture copied. Copy the X-ray first, then paste.');
      return;
    }
    setState(() => msg = null);
    widget.onImage(img);
  }

  Future<void> _file() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    for (final f in files) {
      widget.onImage(await f.readAsBytes());
    }
  }

  @override
  Widget build(BuildContext context) {
    final touch = isPhone(context);
    return Focus(
      focusNode: focus,
      onFocusChange: (v) => setState(() => focused = v),
      onKeyEvent: (n, e) {
        final ctrl = HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;
        if (e is KeyDownEvent && ctrl && e.logicalKey == LogicalKeyboardKey.keyV) {
          _paste();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () => focus.requestFocus(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.all(widget.compact ? 16 : 20),
          decoration: BoxDecoration(
            color: focused ? T.brandSoft.withValues(alpha: 0.55) : T.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: focused ? T.brand : T.line, width: focused ? 2 : 1.4),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(color: T.ink, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.radio_button_unchecked, color: Colors.white70),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(focused ? 'Press Ctrl + V to paste' : 'Add X-ray photo', style: T.body(16, w: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(touch ? 'Paste a copied picture or choose a photo' : 'Copy in your X-ray software, click here, press Ctrl + V',
                      style: T.body(14, color: T.inkSoft)),
                ]),
              ),
            ]),
            if (msg != null) ...[
              const SizedBox(height: 8),
              Text(msg!, style: T.body(14, color: T.danger, w: FontWeight.w500)),
            ],
            const SizedBox(height: 12),
            Wrap(spacing: 10, runSpacing: 10, children: [
              Btn('Paste', icon: Icons.content_paste_rounded, kind: BtnKind.teal, onTap: _paste),
              Btn(touch ? 'Photo / file' : 'Choose file', icon: Icons.image_outlined, kind: BtnKind.ghost, onTap: _file),
            ]),
          ]),
        ),
      ),
    );
  }
}

class XrayThumb extends StatelessWidget {
  final Uint8List bytes;
  final double size;
  final VoidCallback? onRemove;
  final String? label;
  const XrayThumb(this.bytes, {super.key, this.size = 96, this.onRemove, this.label});
  @override
  Widget build(BuildContext context) => Press(
        onTap: () => viewImage(context, bytes, label: label),
        child: Stack(children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: T.ink, borderRadius: BorderRadius.circular(10)),
            clipBehavior: Clip.antiAlias,
            child: Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: Press(
                onTap: onRemove,
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.close_rounded, size: 17, color: T.danger),
                ),
              ),
            ),
        ]),
      );
}

void viewImage(BuildContext context, Uint8List bytes, {String? label}) {
  showDialog(
    context: context,
    barrierColor: Colors.black.withValues(alpha: 0.92),
    builder: (c) => Stack(children: [
      Positioned.fill(
        child: InteractiveViewer(
          maxScale: 6,
          child: Center(child: Image.memory(bytes)),
        ),
      ),
      Positioned(
        top: 20,
        right: 20,
        child: IconButton(
          onPressed: () => Navigator.pop(c),
          icon: const Icon(Icons.close_rounded, color: Colors.white),
          style: IconButton.styleFrom(backgroundColor: Colors.white12, fixedSize: const Size(52, 52)),
        ),
      ),
      if (label != null)
        Positioned(left: 24, top: 30, child: Text(label, style: T.body(16, color: Colors.white, w: FontWeight.w600))),
      Positioned(
        bottom: 24,
        left: 0,
        right: 0,
        child: Center(child: Text('Pinch or scroll to zoom', style: T.body(13, color: Colors.white54))),
      ),
    ]),
  );
}
