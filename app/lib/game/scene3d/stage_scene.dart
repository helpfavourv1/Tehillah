import 'package:flutter_scene/scene.dart';

/// A 3D picture that a stage widget can host: it builds itself once and is
/// then posed every frame from the world it draws. It decides nothing about
/// the game.
abstract interface class StageScene {
  Scene get scene;

  /// Builds everything. Throws if the device cannot do 3D or an asset is
  /// missing; the stage then reports the scene as unavailable.
  Future<void> load();

  /// Poses everything for this instant.
  void sync();

  /// Adds the stadium model and its crowd after the pitch is already on
  /// screen, so the player never waits on them. With [lite] (a device already
  /// found slow) simple stands and no shadows go up instead. Never throws.
  Future<void> enhance({required bool lite});

  /// Lightens the picture for a slow device (a thinner crowd). Called at most
  /// once, while the scene is on screen.
  void reduceDetail();

  void dispose();
}
