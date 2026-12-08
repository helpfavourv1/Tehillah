import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/ports/log_port.dart';
import 'package:tehillah/platform/commentary_service.dart';

import '../fakes/fake_storage.dart';

final class _FakeEngine implements SpeechEngine {
  final Set<String> voices = <String>{'en-US', 'es-ES'};
  final List<String> events = <String>[];
  bool throwOnSay = false;

  @override
  Future<bool> hasVoice(String languageTag) async => voices.contains(languageTag);

  @override
  Future<void> setVoice(String languageTag) async => events.add('voice:$languageTag');

  @override
  Future<void> say(String text) async {
    if (throwOnSay) {
      throw StateError('engine broke');
    }
    events.add('say:$text');
  }

  @override
  Future<void> stop() async => events.add('stop');
}

void main() {
  late _FakeEngine engine;
  late FakeLog log;
  late CommentaryService service;

  setUp(() {
    engine = _FakeEngine();
    log = FakeLog();
    service = CommentaryService(log: log, engine: engine);
  });

  test('sets the voice once, cuts off the previous line, then speaks', () async {
    await service.speak('Goal!', languageTag: 'en-US');
    await service.speak('Saved!', languageTag: 'en-US');
    expect(engine.events, <String>['voice:en-US', 'stop', 'say:Goal!', 'stop', 'say:Saved!']);
  });

  test('changes the voice when the language changes', () async {
    await service.speak('Goal!', languageTag: 'en-US');
    await service.speak('Gol!', languageTag: 'es-ES');
    expect(engine.events, contains('voice:es-ES'));
    expect(engine.events.last, 'say:Gol!');
  });

  test('says nothing when commentary is off, and stops what is being said', () async {
    service.setEnabled(enabled: false);
    await service.speak('Goal!', languageTag: 'en-US');
    expect(engine.events.where((String e) => e.startsWith('say')), isEmpty);
    expect(engine.events, contains('stop'));
  });

  test('stays silent, and logs once, for a language the phone has no voice for', () async {
    await service.speak('x', languageTag: 'ja-JP');
    await service.speak('y', languageTag: 'ja-JP');
    expect(engine.events, isEmpty);
    expect(log.lines.where((String l) => l.contains('no voice')).length, 1);
  });

  test('ignores blank text', () async {
    await service.speak('   ', languageTag: 'en-US');
    expect(engine.events, isEmpty);
  });

  test('an engine failure is logged once and never thrown', () async {
    engine.throwOnSay = true;
    await service.speak('Goal!', languageTag: 'en-US');
    await service.speak('Goal!', languageTag: 'en-US');
    expect(log.lines.where((String l) => l.contains('speech failed')).length, 1);
  });

  test('stop and dispose are safe', () async {
    await service.stop();
    await service.dispose();
    expect(engine.events, <String>['stop', 'stop']);
  });
}
