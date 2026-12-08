import 'dart:ui';

import 'package:flame/components.dart';
import 'package:tehillah/game/components/goal.dart';
import 'package:tehillah/game/components/pitch.dart';
import 'package:tehillah/game/components/sling_layers.dart';
import 'package:tehillah/game/scene_game.dart';
import 'package:tehillah/game/sling_world.dart';

/// The Sling and Stone scene's game layer. With [flatRig] it draws the whole
/// scene itself: the pitch and goal frame as a wall, with moving targets and
/// the stone. Without it the 3D stage behind draws the scene and this game
/// draws nothing; if that stage cannot run, [useFlatRig] switches this game
/// over. Aim and HUD are ordinary Flutter widgets above it either way.
class SlingGame extends SceneGame {
  SlingGame({required super.palette, bool flatRig = true}) : _flatRig = flatRig;

  bool _flatRig;
  bool _flatAdded = false;

  bool get flatRig => _flatRig;

  /// What is happening in the round.
  final SlingWorld scene = SlingWorld();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await add(scene);
    if (_flatRig) {
      await _addFlatRig();
    }
  }

  /// Draws the scene here with the flat rig, for devices that cannot run the
  /// 3D stage.
  Future<void> useFlatRig() async {
    _flatRig = true;
    scene.windupSeconds = 0;
    if (isLoaded) {
      await _addFlatRig();
    }
  }

  @override
  Color backgroundColor() => _flatRig ? super.backgroundColor() : const Color(0x00000000);

  Future<void> _addFlatRig() async {
    if (_flatAdded) {
      return;
    }
    _flatAdded = true;
    await addAll(<Component>[
      Pitch(),
      SlingBackdrop(),
      SlingTargets(scene),
      GoalFrame(),
      SlingStone(scene),
    ]);
  }
}
