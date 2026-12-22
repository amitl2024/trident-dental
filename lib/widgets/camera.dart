import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/tokens.dart';
import 'ui.dart';

/// Opens the camera full screen. Gives back the picture, or null if it was closed.
Future<Uint8List?> takePhoto(BuildContext context, {required String title}) => Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(fullscreenDialog: true, builder: (_) => _CameraScreen(title: title)),
    );

/// A file name for a camera picture. It ends in .jpg so the app shows it as a picture.
String photoName() => 'photo_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.jpg';

class _CameraScreen extends StatefulWidget {
  final String title;
  const _CameraScreen({required this.title});
  @override
  State<_CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<_CameraScreen> {
  List<CameraDescription> cameras = [];
  int current = 0;
  CameraController? ctrl;
  Uint8List? shot; // the picture waiting for "Use photo" or "Retake"
  String? error;
  bool busy = true;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    ctrl?.dispose(); // also turns the camera light off
    super.dispose();
  }

  Future<void> _open({int? index}) async {
    setState(() {
      busy = true;
      error = null;
    });
    CameraController? next;
    try {
      final old = ctrl;
      ctrl = null;
      await old?.dispose();
      if (cameras.isEmpty) {
        cameras = await availableCameras();
        // The back camera is the right one for photographing papers.
        final back = cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
        current = back < 0 ? 0 : back;
      }
      if (cameras.isEmpty) throw CameraException('cameraNotFound', null);
      current = index ?? current;
      next = CameraController(cameras[current], ResolutionPreset.veryHigh, enableAudio: false);
      await next.initialize();
      if (!mounted) {
        await next.dispose();
        return;
      }
      setState(() {
        ctrl = next;
        busy = false;
      });
    } catch (e) {
      next?.dispose().ignore();
      _fail(e);
    }
  }

  Future<void> _shoot() async {
    setState(() => busy = true);
    try {
      final bytes = await (await ctrl!.takePicture()).readAsBytes();
      if (!mounted) return;
      setState(() {
        shot = bytes;
        busy = false;
      });
    } catch (e) {
      _fail(e);
    }
  }

  void _fail(Object e) {
    if (!mounted) return;
    final code = e is CameraException ? e.code.toLowerCase() : '';
    setState(() {
      busy = false;
      error = code.contains('denied') || code.contains('permission') || code.contains('notallowed')
          ? 'The camera is blocked. Allow it for this app in the browser or phone settings, then try again.'
          : code.contains('notfound')
              ? 'No camera found on this device.'
              : 'The camera did not open. Close other apps that use it, then try again.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Row(children: [
              Expanded(child: Text(widget.title, style: T.body(17, color: Colors.white, w: FontWeight.w700))),
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ]),
          ),
          Expanded(child: Center(child: _view())),
          Padding(padding: const EdgeInsets.all(20), child: SizedBox(height: 72, child: Center(child: _buttons()))),
        ]),
      ),
    );
  }

  Widget _view() {
    if (error != null) {
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Text(error!, textAlign: TextAlign.center, style: T.body(16, color: Colors.white)),
      );
    }
    if (shot != null) return Image.memory(shot!, fit: BoxFit.contain);
    if (ctrl == null) return const CircularProgressIndicator(color: Colors.white);
    return CameraPreview(ctrl!);
  }

  Widget _buttons() {
    if (error != null) {
      return Btn('Try again', icon: Icons.refresh_rounded, kind: BtnKind.ghost, onTap: _open);
    }
    if (shot != null) {
      return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Btn('Retake', icon: Icons.refresh_rounded, kind: BtnKind.ghost, big: true, onTap: () => setState(() => shot = null)),
        const SizedBox(width: 12),
        Btn('Use photo', icon: Icons.check_rounded, big: true, onTap: () => Navigator.pop(context, shot)),
      ]);
    }
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      const SizedBox(width: 64),
      Semantics(
        button: true,
        label: 'Take photo',
        child: Press(
          onTap: busy ? null : _shoot,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.white38, width: 5)),
            child: const Icon(Icons.photo_camera_rounded, color: T.teal, size: 28),
          ),
        ),
      ),
      SizedBox(
        width: 64,
        child: cameras.length < 2
            ? null
            : IconButton(
                tooltip: 'Switch camera',
                onPressed: busy ? null : () => _open(index: (current + 1) % cameras.length),
                icon: const Icon(Icons.cameraswitch_outlined, color: Colors.white),
              ),
      ),
    ]);
  }
}
