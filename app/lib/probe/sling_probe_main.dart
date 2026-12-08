import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Animation;
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/core/logic/modifiers.dart';
import 'package:tehillah/game/scene3d/sling_scene.dart';
import 'package:tehillah/game/scene3d/stage_3d.dart';
import 'package:tehillah/game/sling_controller.dart';
import 'package:tehillah/game/sling_game.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:tehillah/theme/tokens.dart';

/// CI probe, never shipped: the real 3D Sling and Stone stage under the real
/// game layer, throwing a fixed series of stones so the emulator screenshots
/// show the wind-up, release, flight and the targets.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Probe());
}

class _Probe extends StatefulWidget {
  const _Probe();

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  late final SlingGame _game = SlingGame(palette: AppPalette.light, flatRig: false);
  late final SlingController _controller = SlingController(world: _game.scene, mods: Modifiers.none);
  Timer? _timer;
  int _next = 0;

  void _ready() {
    debugPrint('SPIKE clips: sling probe ready');
    _controller.start(7);
    _throw();
    _timer = Timer.periodic(const Duration(seconds: 12), (Timer t) => _throw());
  }

  void _throw() {
    final List<SlingTarget> targets = _game.scene.targets;
    if (targets.isEmpty) {
      return;
    }
    // Aims at each target in turn where it will be on arrival, so the
    // screenshots show hits as well as the flight.
    final SlingTarget t = targets[_next % targets.length];
    _next++;
    final double arrival =
        _game.scene.seconds + SlingScene.windupSeconds + SlingTuning.stoneFlightSeconds;
    final bool sent = _controller.release(direction: t.xAt(arrival), elevation: t.y);
    debugPrint('SPIKE clips: throw $_next sent=$sent');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _game.scene.windupSeconds = SlingScene.windupSeconds;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Stage3D(
            create: () => SlingScene(_game.scene, palette: AppPalette.light),
            backdrop: const Color(0xFF101418),
            onUnavailable: () => debugPrint('SPIKE FAILED: 3D unavailable'),
            onReady: _ready,
            loadTimeout: const Duration(minutes: 3),
            adaptDetail: false,
          ),
          GameWidget<SlingGame>(game: _game),
        ],
      ),
    );
  }
}
