import 'dart:math' as math;
import 'dart:ui';

import 'package:tehillah/game/art/stadium_painter.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/theme/tokens.dart';

/// The crowd's reaction to a goal: camera flashes pop across the stand and a
/// lighter wave of waving arms rises, fading over a few seconds. Nothing is
/// drawn when the crowd is quiet or under Reduce Motion.
class CrowdLife extends SceneLayer {
  CrowdLife(this.scene) : super(priority: 5);

  final MatchWorld scene;

  @override
  void paintScene(Canvas canvas, PitchProjection p, AppPalette c) {
    final double energy = scene.crowdEnergy;
    if (energy <= 0) {
      return;
    }
    final StandBounds b = StadiumPainter.standBounds(p);
    final double w = b.right - b.left;
    final double h = b.bottom - b.top;
    final int tick = (scene.sinceContact * 9).floor();
    final int count = (46 * energy).ceil();
    final Paint flash = Paint()..color = const Color(0xFFFFFFFF);
    for (int i = 0; i < count; i++) {
      final double hash = _hash(i * 31 + tick * 7);
      if (hash < 0.45) {
        continue;
      }
      final double x = b.left + _hash(i * 17 + 3) * w;
      final double y = b.top + (0.1 + 0.85 * _hash(i * 13 + 5)) * h;
      final double r = 1.2 + 2.2 * _hash(i * 7 + tick);
      canvas.drawCircle(Offset(x, y), r, flash);
      canvas.drawLine(Offset(x - r * 2.4, y), Offset(x + r * 2.4, y), Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = 0.8);
      canvas.drawLine(Offset(x, y - r * 2.4), Offset(x, y + r * 2.4), Paint()
        ..color = const Color(0x99FFFFFF)
        ..strokeWidth = 0.8);
    }
    // A shimmer across the stand, brightest at the moment of the goal.
    canvas.drawRect(
      Rect.fromLTRB(b.left, b.top, b.right, b.bottom),
      Paint()..color = Color.fromRGBO(255, 244, 200, 0.10 * energy),
    );
  }

  static double _hash(int n) {
    final double s = math.sin(n * 12.9898) * 43758.5453;
    return s - s.floorToDouble();
  }
}
