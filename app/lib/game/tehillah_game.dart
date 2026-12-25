import 'dart:ui' show Color;

import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/scene_game.dart';

/// The match scene. It owns the [MatchWorld] (what is happening); the 3D stage
/// behind it draws the pitch, figures and ball, and this game draws nothing.
/// The HUD, menus and verse cards around it are ordinary Flutter widgets, so
/// text in every language and direction stays correct.
class TehillahGame extends SceneGame {
  TehillahGame({required super.palette, bool reduceMotion = false}) {
    scene.reduceMotion = reduceMotion;
  }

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
  }

  @override
  Color backgroundColor() => const Color(0x00000000);
}
