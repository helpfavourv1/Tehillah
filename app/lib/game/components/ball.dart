import 'dart:math' as math;
import 'dart:ui';

import 'package:tehillah/game/components/ground_shadow.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/geometry/shot_trajectory.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:tehillah/theme/tokens.dart';

/// The ball: a white sphere with dark panels that roll as it flies. Each ball
/// the player earns carries a ring of gold studs (one to nine) so they are told
/// apart by shape and not by colour. In front of the goal it is drawn above the
/// frame; once it is behind the line it goes under the frame and the keeper so
/// it sits inside the net.
class Ball extends SceneLayer {
  Ball(this.scene) : super(priority: front);

  static const int front = 30;
  static const int behind = 14;

  final MatchWorld scene;

  @override
  void update(double dt) {
    super.update(dt);
    final int want = scene.ballBehindGoalLine ? behind : front;
    if (priority != want) {
      priority = want;
    }
  }

  @override
  void paintScene(Canvas canvas, PitchProjection p, AppPalette c) {
    final WorldPoint b = scene.ballPosition;
    final ScreenPoint? s = p.project(b.x, b.y, b.z);
    if (s == null) {
      return;
    }
    final ScreenPoint? ground = p.project(b.x, 0, b.z);
    if (ground != null && b.z >= 0) {
      final double lift = math.max(1 - b.y / 3, 0.35);
      GroundShadow.paint(
        canvas,
        Offset(ground.x, ground.y),
        Tuning.ballRadius * 2.6 * Tuning.ballDrawScale * ground.scale * lift,
      );
    }
    final double r = math.max(Tuning.ballRadius * Tuning.ballDrawScale * s.scale, 3);
    final Offset centre = Offset(s.x, s.y);
    final double spin = scene.ballSpin;

    // The sphere: white, a shaded crescent on the lower right, a bright spot.
    canvas.drawCircle(centre, r, Paint()..color = const Color(0xFFF7F8FA));
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: centre, radius: r)));
    if (r >= 6) {
      final Paint panel = Paint()..color = c.ballInk;
      _panel(canvas, centre, r, spin, 0.0, 0.34, panel);
      for (int i = 0; i < 5; i++) {
        final double a = spin + i * 2 * math.pi / 5 + 0.3;
        _panel(canvas, centre + Offset(math.cos(a), math.sin(a)) * (r * 0.86), r, spin + a, 0.0, 0.26, panel);
      }
    } else {
      canvas.drawCircle(centre, r * 0.34, Paint()..color = c.ballInk);
    }
    canvas.drawCircle(
      centre + Offset(r * 0.30, r * 0.34),
      r * 1.02,
      Paint()
        ..color = const Color(0x2B000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.62,
    );
    canvas.restore();
    canvas.drawCircle(
      centre + Offset(-r * 0.32, -r * 0.34),
      r * 0.2,
      Paint()..color = const Color(0xB3FFFFFF),
    );
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..color = c.ballInk.withValues(alpha: 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, r * 0.07),
    );
    final int n = scene.ballMarks.clamp(1, 9);
    if (n > 1 && r >= 8) {
      final Paint gold = Paint()..color = c.starFill;
      for (int i = 0; i < n; i++) {
        final double a = spin * 0.5 + 2 * math.pi * i / n;
        canvas.drawCircle(centre + Offset(math.cos(a), math.sin(a)) * (r * 0.62), r * 0.075, gold);
      }
    }
  }

  void _panel(Canvas canvas, Offset at, double r, double turn, double unused, double size, Paint paint) {
    final Path path = Path();
    for (int i = 0; i < 5; i++) {
      final double a = turn + i * 2 * math.pi / 5 - math.pi / 2;
      final Offset v = at + Offset(math.cos(a), math.sin(a)) * (r * size);
      if (i == 0) {
        path.moveTo(v.dx, v.dy);
      } else {
        path.lineTo(v.dx, v.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }
}
