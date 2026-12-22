import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Free speech-to-text using the phone's / browser's own engine (no paid API).
class Voice {
  static final _stt = SpeechToText();
  static bool _ready = false;

  static bool get supported => kIsWeb || defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS;

  static Future<bool> init() async {
    if (_ready) return true;
    if (!supported) return false;
    try {
      _ready = await _stt.initialize();
    } catch (_) {
      _ready = false;
    }
    return _ready;
  }

  static bool get listening => _stt.isListening;

  /// [lang]: en_IN, mr_IN or hi_IN
  static Future<bool> start({required String lang, required void Function(String text, bool done) onText}) async {
    if (!await init()) return false;
    await _stt.listen(
      localeId: lang,
      onResult: (r) => onText(r.recognizedWords, r.finalResult),
      listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation, cancelOnError: true),
      pauseFor: const Duration(seconds: 4),
      listenFor: const Duration(minutes: 2),
    );
    return true;
  }

  static Future<void> stop() => _stt.stop();
}
