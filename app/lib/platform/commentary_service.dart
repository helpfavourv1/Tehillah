import 'package:flutter_tts/flutter_tts.dart';
import 'package:tehillah/core/ports/commentary_port.dart';
import 'package:tehillah/core/ports/log_port.dart';

/// What the service needs from a speech engine. The real one wraps the phone's
/// text-to-speech; tests use a fake.
abstract interface class SpeechEngine {
  Future<bool> hasVoice(String languageTag);

  Future<void> setVoice(String languageTag);

  Future<void> say(String text);

  Future<void> stop();
}

/// The phone's own text-to-speech through the platform plugin.
final class PlatformSpeechEngine implements SpeechEngine {
  PlatformSpeechEngine({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _configured = false;

  Future<void> _configure() async {
    if (_configured) {
      return;
    }
    _configured = true;
    await _tts.setSpeechRate(0.5);
    await _tts.setPitch(1.0);
    await _tts.setVolume(1.0);
  }

  @override
  Future<bool> hasVoice(String languageTag) async {
    final Object? answer = await _tts.isLanguageAvailable(languageTag);
    return answer == true || answer == 1;
  }

  @override
  Future<void> setVoice(String languageTag) async {
    await _configure();
    await _tts.setLanguage(languageTag);
  }

  @override
  Future<void> say(String text) async {
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}

/// Spoken commentary. Nothing here can fail loudly: a phone without a voice,
/// a missing language pack or a plugin error just means silence, logged once.
final class CommentaryService implements CommentaryPort {
  CommentaryService({required this.log, SpeechEngine? engine})
      : _engine = engine ?? PlatformSpeechEngine();

  final LogPort log;
  final SpeechEngine _engine;

  bool _enabled = true;
  String? _voice;
  final Set<String> _missing = <String>{};
  bool _failureLogged = false;

  @override
  void setEnabled({required bool enabled}) {
    _enabled = enabled;
    if (!enabled) {
      _stopQuietly();
    }
  }

  @override
  Future<void> speak(String text, {required String languageTag}) async {
    if (!_enabled || text.trim().isEmpty || _missing.contains(languageTag)) {
      return;
    }
    try {
      if (_voice != languageTag) {
        if (!await _engine.hasVoice(languageTag)) {
          _missing.add(languageTag);
          log.log(LogLevel.info, 'commentary', 'no voice for $languageTag; staying silent');
          return;
        }
        await _engine.setVoice(languageTag);
        _voice = languageTag;
      }
      await _engine.stop();
      if (!_enabled) {
        return;
      }
      await _engine.say(text);
    } on Object catch (error) {
      _failed(error);
    }
  }

  @override
  Future<void> stop() async => _stopQuietly();

  @override
  Future<void> dispose() async => _stopQuietly();

  void _stopQuietly() {
    _engine.stop().catchError((Object error) => _failed(error));
  }

  void _failed(Object error) {
    if (_failureLogged) {
      return;
    }
    _failureLogged = true;
    log.log(LogLevel.warning, 'commentary', 'speech failed: $error');
  }
}
