import 'dart:ui';

import 'package:tehillah/game/art/body_pose.dart';
import 'package:tehillah/game/art/player_look.dart';
import 'package:tehillah/game/art/player_painter.dart';
import 'package:tehillah/game/art/poses.dart';
import 'package:tehillah/game/components/ground_shadow.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/theme/tokens.dart';

/// The people at the edge of the pitch: the referee near the penalty area and
/// two ball boys by the boards. They stand and watch; they react to a goal.
class Officials extends SceneLayer {
  Officials(this.scene, {required this.referee}) : super(priority: referee ? 26 : 6);

  final MatchWorld scene;

  /// True for the referee (in front of the goal), false for the ball boys
  /// (behind it, in front of the boards).
  final bool referee;

  static const List<({double x, double z, int look})> _boys = <({double x, double z, int look})>[
    (x: -6.4, z: -5.4, look: 0),
    (x: 5.9, z: -5.4, look: 1),
  ];

  @override
  void paintScene(Canvas canvas, PitchProjection p, AppPalette c) {
    if (referee) {
      _one(canvas, p, 3.3, 8.2, Art.referee(), 0);
      return;
    }
    for (final ({double x, double z, int look}) b in _boys) {
      _one(canvas, p, b.x, b.z, Art.ballBoy(b.look), b.look + 1);
    }
  }

  void _one(Canvas canvas, PitchProjection p, double x, double z, PlayerLook look, int salt) {
    final ScreenPoint? ground = p.project(x, 0, z);
    if (ground == null || ground.x < -ground.scale || ground.x > p.width + ground.scale) {
      return;
    }
    GroundShadow.paint(canvas, Offset(ground.x, ground.y), 0.55 * ground.scale);
    final double cheer = scene.crowdEnergy;
    final BodyPose pose = Poses.watching(scene.clock + salt * 1.3, armsOut: cheer > 0 ? cheer : 0);
    PlayerPainter.paint(
      canvas,
      pose,
      look,
      origin: Offset(ground.x, ground.y),
      scale: ground.scale,
      facing: Facing.toward,
    );
  }
}
