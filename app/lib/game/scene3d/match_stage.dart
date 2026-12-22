import 'package:flutter/widgets.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/scene3d/match_scene.dart';
import 'package:tehillah/game/scene3d/stage_3d.dart';

/// The 3D pitch behind the match screen. Draws the [MatchWorld] and nothing
/// else; the aim layers and HUD sit on top and share its camera maths.
class MatchStage extends StatelessWidget {
  const MatchStage({
    required this.world,
    required this.backdrop,
    required this.onUnavailable,
    super.key,
    this.onReady,
    this.loading,
    this.loadTimeout = const Duration(seconds: 45),
    this.adaptDetail = true,
  });

  final MatchWorld world;

  /// Shown while the scene loads.
  final Color backdrop;

  final VoidCallback onUnavailable;

  /// Called once the scene has loaded and is on screen.
  final VoidCallback? onReady;

  /// Drawn over [backdrop] while the scene loads.
  final Widget? loading;

  /// After this long without a scene the flat rig takes over.
  final Duration loadTimeout;
  final bool adaptDetail;

  @override
  Widget build(BuildContext context) {
    return Stage3D(
      create: () => MatchScene(world),
      backdrop: backdrop,
      onUnavailable: onUnavailable,
      onReady: onReady,
      loading: loading,
      loadTimeout: loadTimeout,
      adaptDetail: adaptDetail,
    );
  }
}
