import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/logic/commentary_rules.dart';

CommentaryLines _lines() => CommentaryLines(<CommentaryMoment, List<String>>{
      CommentaryMoment.kickoff: <String>['k1', 'k2'],
      CommentaryMoment.goal: <String>['g1', 'g2', 'g3'],
      CommentaryMoment.saved: <String>['s1'],
      CommentaryMoment.post: <String>['p1', 'p2'],
      CommentaryMoment.wide: <String>['w1', 'w2', 'w3', 'w4'],
    });

void main() {
  group('CommentaryLines', () {
    test('refuses a moment with no lines', () {
      expect(
        () => CommentaryLines(<CommentaryMoment, List<String>>{
          CommentaryMoment.goal: <String>['g'],
        }),
        throwsArgumentError,
      );
    });

    test('keeps its lines read-only', () {
      expect(() => _lines().byMoment[CommentaryMoment.goal]!.add('x'), throwsUnsupportedError);
    });
  });

  group('CommentaryScript', () {
    test('never repeats a line twice running for the same moment', () {
      final CommentaryScript script = CommentaryScript(seed: 5);
      final CommentaryLines lines = _lines();
      String? last;
      for (int i = 0; i < 12; i++) {
        final String line = script.next(lines, CommentaryMoment.goal);
        expect(line, isNot(last));
        last = line;
      }
    });

    test('walks through every line before going round again', () {
      final CommentaryScript script = CommentaryScript();
      final CommentaryLines lines = _lines();
      final List<String> seen = <String>[
        for (int i = 0; i < 4; i++) script.next(lines, CommentaryMoment.wide),
      ];
      expect(seen.toSet(), <String>{'w1', 'w2', 'w3', 'w4'});
    });

    test('a single line is simply repeated', () {
      final CommentaryScript script = CommentaryScript(seed: 3);
      final CommentaryLines lines = _lines();
      expect(script.next(lines, CommentaryMoment.saved), 's1');
      expect(script.next(lines, CommentaryMoment.saved), 's1');
    });

    test('the seed changes where a match starts, and is deterministic', () {
      final CommentaryLines lines = _lines();
      String first(int seed) => CommentaryScript(seed: seed).next(lines, CommentaryMoment.goal);
      expect(first(7), first(7));
      expect(<String>{for (int s = 0; s < 3; s++) first(s)}.length, 3);
    });

    test('a negative seed still picks a line', () {
      expect(
        CommentaryScript(seed: -9).next(_lines(), CommentaryMoment.goal),
        isIn(<String>['g1', 'g2', 'g3']),
      );
    });
  });

  group('CommentaryVoice', () {
    test('has a voice tag for each of the 11 app languages', () {
      for (final String code in <String>[
        'en', 'es', 'fr', 'de', 'pt', 'ar', 'hi', 'ja', 'ko', 'zh', 'he',
      ]) {
        expect(CommentaryVoice.tagFor(code), isNotNull, reason: code);
      }
    });

    test('has none for a language the app does not ship', () {
      expect(CommentaryVoice.tagFor('xx'), isNull);
    });
  });
}
