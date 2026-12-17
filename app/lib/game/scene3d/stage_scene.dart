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

  /// Adds the heavy extras (the stadium model and its crowd) after the pitch is
  /// already on screen. With [full] false the device is slow: simple stands go
  /// up instead and nothing costly is loaded. Never throws.
  Future<void> enhance({required bool full});

  /// Lightens the picture for a slow device (a thinner crowd). Called at most
  /// once, while the scene is on screen.
  void reduceDetail();

  void dispose();
}
