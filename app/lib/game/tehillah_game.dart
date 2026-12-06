import 'dart:ui' show Color;

import 'package:flame/components.dart';
import 'package:tehillah/game/components/ball.dart';
import 'package:tehillah/game/components/crowd_life.dart';
import 'package:tehillah/game/components/effects.dart';
import 'package:tehillah/game/components/goal.dart';
import 'package:tehillah/game/components/keeper.dart';
import 'package:tehillah/game/components/officials.dart';
import 'package:tehillah/game/components/pitch.dart';
import 'package:tehillah/game/components/shooter.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/scene_game.dart';

/// The match scene. It owns the [MatchWorld] (what is happening) and the
/// layers that draw it, and hands every layer the current perspective and
/// palette. The HUD, menus and verse cards around it are ordinary Flutter
/// widgets, so text in every language and direction stays correct.
class TehillahGame extends SceneGame {
  /// With [flatRig] the pitch, figures and ball are drawn here by the flat rig.
  /// Without it this game draws nothing but the controls' layers and the 3D
  /// stage behind it draws the scene; if that stage cannot run, [useFlatRig]
  /// switches this game over.
  TehillahGame({required super.palette, bool reduceMotion = false, bool flatRig = true})
      : _flatRig = flatRig {
    scene.reduceMotion = reduceMotion;
  }

  bool _flatRig;
  bool _flatAdded = false;

  bool get flatRig => _flatRig;

  /// What is happening on the pitch.
  final MatchWorld scene = MatchWorld();

  bool get reduceMotion => scene.reduceMotion;

  /// Picks the faces and kits of the figures; call with the match seed.
  set appearanceSeed(int value) {
    scene.appearanceSeed = value;
  }

  set reduceMotion(bool value) {
    scene.reduceMotion = value;
  }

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
      CrowdLife(scene),
      Officials(scene, referee: false),
      Officials(scene, referee: true),
      GoalNet(scene),
      Keeper(scene),
      GoalFrame(),
      Shooter(scene),
      Ball(scene),
      Effects(scene),
    ]);
  }
}
