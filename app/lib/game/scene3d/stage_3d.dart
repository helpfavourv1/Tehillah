import 'dart:async';

import 'package:flutter/widgets.dart' hide Animation;
import 'package:flutter_scene/scene.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tehillah/core/logic/frame_budget.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/scene3d/pitch_camera.dart';
import 'package:tehillah/game/scene3d/stage_scene.dart';

/// Hosts a [StageScene] behind a screen: loads it, shows [backdrop] while it
/// loads, then draws it through the shared pitch camera. The aim layers and HUD
/// sit on top and use the same camera maths.
///
/// When the device cannot run the 3D scene, [onUnavailable] is called once and
/// the screen falls back to the flat rig.
abstract final class Stage3DHealth {
  static const String _slowKey = 'stage3d.slow_since';

  /// How long a slow verdict is trusted, so one unlucky match (a busy phone)
  /// cannot keep a capable device on the light scene for good.
  static const Duration slowMemory = Duration(days: 7);

  /// Whether an earlier match found this device too slow for the full stadium,
  /// so the next one starts light instead of stuttering first.
  static Future<bool> wasSlow() async {
    try {
      final int? at = await SharedPreferencesAsync().getInt(_slowKey);
      if (at == null) {
        return false;
      }
      final Duration age = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(at));
      return age < slowMemory;
    } on Object {
      return false;
    }
  }

  static Future<void> markSlow() async {
    try {
      await SharedPreferencesAsync().setInt(_slowKey, DateTime.now().millisecondsSinceEpoch);
    } on Object {
      // Remembering is a convenience; the match carries on without it.
    }
  }

  /// True once a 3D load has failed (not merely run out of time) in this run:
  /// later stages go straight to the flat rig instead of trying again.
  static bool failed = false;
}

class Stage3D extends StatefulWidget {
  const Stage3D({
    required this.create,
    required this.backdrop,
    required this.onUnavailable,
    super.key,
    this.onReady,
    this.loading,
    this.loadTimeout = const Duration(seconds: 20),
    this.adaptDetail = true,
  });

  /// Makes the scene, once, when the stage is first built.
  final StageScene Function() create;

  /// Shown while the scene loads.
  final Color backdrop;

  final VoidCallback onUnavailable;

  /// Called once the scene has loaded and is on screen.
  final VoidCallback? onReady;

  /// Drawn over [backdrop] while the scene loads.
  final Widget? loading;

  /// A device whose 3D driver never answers must not leave the player on a
  /// blank screen; after this long the flat rig takes over.
  final Duration loadTimeout;

  /// Whether the stage watches its own frame times and asks the scene to lighten
  /// itself on a slow device.
  final bool adaptDetail;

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
    if (Stage3DHealth.failed) {
      debugPrint('Stage3D: 3D failed earlier in this run; using the flat rig');
      widget.onUnavailable();
      return;
    }
    final Stopwatch watch = Stopwatch()..start();
    try {
      final Future<bool> lite = Stage3DHealth.wasSlow();
      await _scene.load().timeout(widget.loadTimeout);
      if (!mounted) {
        return;
      }
      final Duration took = watch.elapsed;
      debugPrint('Stage3D: essentials loaded in ${took.inMilliseconds} ms');
      setState(() => _ready = true);
      widget.onReady?.call();
      // The stadium joins the pitch afterwards; nobody waits on it.
      unawaited(lite.then((bool slow) => _scene.enhance(lite: slow)));
    } on Object catch (error, stack) {
      debugPrint('Stage3D: 3D unavailable: $error\n$stack');
      // A timeout only means this match could not wait: the model keeps
      // unpacking in the background and the next match finds it ready.
      if (error is! TimeoutException) {
        Stage3DHealth.failed = true;
      }
      if (mounted) {
        widget.onUnavailable();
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
      unawaited(Stage3DHealth.markSlow());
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
