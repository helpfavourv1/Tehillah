import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/logic/frame_budget.dart';

bool _feed(FrameBudget b, int frames, double seconds) {
  bool tripped = false;
  for (int i = 0; i < frames; i++) {
    tripped = b.add(seconds) || tripped;
  }
  return tripped;
}

void main() {
  group('FrameBudget', () {
    test('a device that holds 60 frames a second is never tripped', () {
      final FrameBudget b = FrameBudget();
      expect(_feed(b, 2000, 1 / 60), isFalse);
      expect(b.tripped, isFalse);
      expect(b.finished, isTrue);
    });

    test('a device at about 20 frames a second trips once', () {
      final FrameBudget b = FrameBudget();
      expect(_feed(b, 45 + 89, 0.05), isFalse, reason: 'the window is not complete yet');
      expect(b.add(0.05), isTrue);
      expect(b.tripped, isTrue);
      expect(_feed(b, 500, 0.05), isFalse, reason: 'it answers only once');
    });

    test('the warm-up frames are ignored', () {
      final FrameBudget b = FrameBudget();
      expect(_feed(b, 45, 0.08), isFalse);
      expect(_feed(b, 90, 1 / 60), isFalse);
      expect(b.tripped, isFalse);
    });

    test('a device that spends over four seconds on the warm-up trips at once', () {
      final FrameBudget b = FrameBudget();
      expect(_feed(b, 20, 0.3), isTrue);
      expect(b.tripped, isTrue);
      expect(b.add(0.3), isFalse, reason: 'it answers only once');
    });

    test('one long pause does not trip a healthy device', () {
      final FrameBudget b = FrameBudget();
      _feed(b, 45, 1 / 60);
      _feed(b, 89, 1 / 60);
      expect(b.add(5), isFalse, reason: 'the pause counts as half a second at most');
      expect(b.tripped, isFalse);
    });

    test('a device that takes over half a second a frame still trips', () {
      final FrameBudget b = FrameBudget();
      expect(_feed(b, 45 + 90, 0.55), isTrue);
    });

    test('a slowdown after a good first window is still caught', () {
      final FrameBudget b = FrameBudget(warmupFrames: 0, windowFrames: 10);
      expect(_feed(b, 10, 1 / 60), isFalse);
      expect(_feed(b, 10, 0.06), isTrue);
    });

    test('a device is checked for a limited number of windows', () {
      final FrameBudget b = FrameBudget(warmupFrames: 0, windowFrames: 5, windows: 2);
      expect(_feed(b, 10, 1 / 60), isFalse);
      expect(b.finished, isTrue);
      expect(_feed(b, 50, 0.1), isFalse);
    });
  });
}
