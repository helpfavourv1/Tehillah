import 'package:flutter_scene/scene.dart';

/// Flutter Scene's shared GPU resources are created once per process. Stages
/// that start together (a rebuilt screen, an orientation change) must wait on
/// the same call: starting it twice at once can stall the second.
abstract final class SceneGpu {
  static Future<void>? _ready;

  static Future<void> ensure() {
    return _ready ??= Scene.initializeStaticResources().catchError((Object error) {
      _ready = null;
      throw error;
    });
  }
}
