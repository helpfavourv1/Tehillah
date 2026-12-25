import 'dart:ui';

import 'package:flame/components.dart';
import 'package:tehillah/game/scene_game.dart';
import 'package:tehillah/game/sling_world.dart';

/// The Sling and Stone scene's game layer. The 3D stage behind it draws the
/// scene; this game holds the world and draws nothing. Aim and HUD are
/// ordinary Flutter widgets above it.
class SlingGame extends SceneGame {
  SlingGame({required super.palette});

  /// What is happening in the round.
  final SlingWorld scene = SlingWorld();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    await add(scene);
  }

  @override
  Color backgroundColor() => const Color(0x00000000);
}
