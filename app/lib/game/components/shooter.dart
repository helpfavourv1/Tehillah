import 'dart:ui';

import 'package:tehillah/core/models/match_side.dart';
import 'package:tehillah/game/art/body_pose.dart';
import 'package:tehillah/game/art/player_look.dart';
import 'package:tehillah/game/art/player_painter.dart';
import 'package:tehillah/game/art/poses.dart';
import 'package:tehillah/game/components/ground_shadow.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/theme/tokens.dart';

/// The player taking the kick, seen from behind: waiting, running up, striking,
/// then celebrating or looking down.
class Shooter extends SceneLayer {
  Shooter(this.scene) : super(priority: 27);

  final MatchWorld scene;

  @override
  void paintScene(Canvas canvas, PitchProjection p, AppPalette c) {
    final ShooterState st = scene.shooter;
    final ScreenPoint? ground = p.project(st.x, 0, st.z);
    if (ground == null) {
      return;
    }
    GroundShadow.paint(canvas, Offset(ground.x, ground.y), 0.55 * ground.scale);
    final BodyPose pose = Poses.shooter(
      run: scene.shooterRun,
      swing: st.swing,
      mood: scene.shooterMood,
      moodTime: scene.moodTime,
      clock: scene.clock,
      settle: scene.shooterSettle,
    );
    PlayerPainter.paint(
      canvas,
      pose,
      Art.shooter(isPlayer: scene.shooterSide == MatchSide.player, seed: scene.appearanceSeed),
      origin: Offset(ground.x, ground.y),
      scale: ground.scale,
      facing: Facing.away,
    );
  }
}
