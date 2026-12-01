import 'dart:ui';

import 'package:tehillah/game/art/body_pose.dart';
import 'package:tehillah/game/art/player_look.dart';
import 'package:tehillah/game/art/player_painter.dart';
import 'package:tehillah/game/art/poses.dart';
import 'package:tehillah/game/components/ground_shadow.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/geometry/keeper_motion.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:tehillah/theme/tokens.dart';

/// The goalkeeper, facing the shooter: a ready crouch, then a dive to the place
/// the rules chose.
class Keeper extends SceneLayer {
  Keeper(this.scene) : super(priority: 20);

  final MatchWorld scene;

  @override
  void paintScene(Canvas canvas, PitchProjection p, AppPalette c) {
    final KeeperPose k = scene.keeperPose;
    final ScreenPoint? ground = p.project(0, 0, Tuning.keeperZ);
    if (ground == null) {
      return;
    }
    // The shadow follows the keeper along the ground and shrinks as he leaves it.
    final ScreenPoint? under = p.project(k.x, 0, Tuning.keeperZ);
    if (under != null) {
      GroundShadow.paint(canvas, Offset(under.x, under.y), 0.6 * under.scale * (1 - 0.35 * k.stretch));
    }
    final BodyPose pose = Poses.keeper(
      x: k.x,
      y: k.y,
      tilt: k.tilt,
      stretch: k.stretch,
      clock: scene.clock,
      mood: scene.keeperMood,
      moodTime: scene.moodTime,
    );
    PlayerPainter.paint(
      canvas,
      pose,
      Art.keeper(seed: scene.appearanceSeed),
      origin: Offset(ground.x, ground.y),
      scale: ground.scale,
      facing: Facing.toward,
    );
  }
}
