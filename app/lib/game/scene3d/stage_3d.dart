import 'dart:async';

import 'package:flutter/widgets.dart' hide Animation;
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/core/logic/frame_budget.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/scene3d/pitch_camera.dart';
import 'package:tehillah/game/scene3d/stage_scene.dart';

/// Hosts a [StageScene] behind a screen: loads it, shows [backdrop] while it
/// loads, then draws it through the shared pitch camera. The aim layers and HUD
/// sit on top and use the same camera maths.
///
/// There is no flat fallback: when the scene cannot load, [onFailed] is called
/// once and the screen offers a retry.
class Stage3D extends StatefulWidget {
  const Stage3D({
    required this.create,
    required this.backdrop,
    required this.onFailed,
    super.key,
    this.onReady,
    this.loading,
    this.adaptDetail = true,
  });

  /// Makes the scene, once, when the stage is first built.
  final StageScene Function() create;

  /// Shown while the scene loads.
  final Color backdrop;

  /// Called once when the scene could not be loaded.
  final VoidCallback onFailed;

  /// Called once the scene has loaded and is on screen.
  final VoidCallback? onReady;

  /// Drawn over [backdrop] while the scene loads.
  final Widget? loading;

  /// Whether the stage watches its own frame times and asks the scene to lighten
  /// itself on a slow device.
  final bool adaptDetail;

  /// Test hook: when true no scene is loaded and the stage stays on its loading
  /// view, so widget tests never run the real model unpack.
  static bool debugSkipLoad = false;

  @override
  State<Stage3D> createState() => _Stage3DState();
}

class _Stage3DState extends State<Stage3D> {
  late final StageScene _scene = widget.create();
  bool _ready = false;
  final FrameBudget _budget = FrameBudget();
  Duration _lastElapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      if (Stage3D.debugSkipLoad) {
        await Completer<void>().future;
      }
      await _scene.load();
      if (mounted) {
        setState(() => _ready = true);
        widget.onReady?.call();
      }
    } on Object catch (error, stack) {
      debugPrint('Stage3D: 3D unavailable: $error\n$stack');
      if (mounted) {
        widget.onFailed();
      }
    }
  }

  void _watchFrame(Duration elapsed) {
    final Duration step = elapsed - _lastElapsed;
    _lastElapsed = elapsed;
    if (!widget.adaptDetail || step <= Duration.zero) {
      return;
    }
    if (_budget.add(step.inMicroseconds / Duration.microsecondsPerSecond)) {
      debugPrint('Stage3D: slow frames, lightening the scene');
      _scene.reduceDetail();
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
      return ColoredBox(
        color: widget.backdrop,
        child: SizedBox.expand(child: widget.loading),
      );
    }
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final PitchProjection projection = PitchProjection.fit(box.maxWidth, box.maxHeight);
        return SceneView(
          _scene.scene,
          cameraBuilder: (Duration elapsed) => PitchCamera(projection),
          onTick: (Duration elapsed, double dt) {
            _scene.sync();
            _watchFrame(elapsed);
          },
        );
      },
    );
  }
}
