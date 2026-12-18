import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/game/scene3d/clip_table.dart';
import 'package:tehillah/game/scene3d/figure_rig.dart';

void main() {
  test('every clip the rig starts has a listed length', () {
    for (final String name in FigureRig.clipStart.keys) {
      expect(ClipTable.duration.containsKey(name), isTrue, reason: name);
    }
  });

  test('clips are laid end to end without overlapping', () {
    final List<MapEntry<String, double>> ordered = FigureRig.clipStart.entries.toList()
      ..sort((MapEntry<String, double> a, MapEntry<String, double> b) => a.value.compareTo(b.value));
    for (int i = 0; i + 1 < ordered.length; i++) {
      final double end = ordered[i].value + (ClipTable.duration[ordered[i].key] ?? 0) + 0.033;
      expect(end, lessThan(ordered[i + 1].value), reason: ordered[i].key);
    }
  });
}
