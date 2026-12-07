import 'dart:async';

import 'package:flutter/widgets.dart' hide Animation;
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/scene3d/match_scene.dart';
import 'package:tehillah/game/scene3d/pitch_camera.dart';

/// The 3D pitch behind the match screen. Draws the [MatchWorld] and nothing
/// else; the aim layers and HUD sit on top and share its camera maths.
///
/// When the device cannot run the 3D scene, [onUnavailable] is called once and
/// the screen falls back to the flat rig.
class MatchStage extends StatefulWidget {
  const MatchStage({
    required this.world,
    required this.backdrop,
    required this.onUnavailable,
    super.key,
    this.onReady,
    this.loadTimeout = const Duration(seconds: 25),
  });

  final MatchWorld world;

  /// Shown while the scene loads.
  final Color backdrop;

  final VoidCallback onUnavailable;

  /// Called once the scene has loaded and is on screen.
  final VoidCallback? onReady;

  /// A device whose 3D driver never answers must not leave the player on a
  /// blank screen; after this long the flat rig takes over.
  final Duration loadTimeout;

  @override
  State<MatchStage> createState() => _MatchStageState();
}

class _MatchStageState extends State<MatchStage> {
  late final MatchScene _scene = MatchScene(widget.world);
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _scene.load().timeout(widget.loadTimeout);
      if (mounted) {
        setState(() => _ready = true);
        widget.onReady?.call();
      }
    } on Object catch (error, stack) {
      debugPrint('MatchStage: 3D unavailable: $error\n$stack');
      if (mounted) {
        widget.onUnavailable();
      }
    }
  }

  @override
  void dispose() {
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return ColoredBox(color: widget.backdrop, child: const SizedBox.expand());
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final PitchProjection projection = PitchProjection.fit(box.maxWidth, box.maxHeight);
        return SceneView(
          _scene.scene,
          cameraBuilder: (Duration elapsed) => PitchCamera(projection),
          onTick: (Duration elapsed, double dt) => _scene.sync(),
        );
      },
    );
  }
}
