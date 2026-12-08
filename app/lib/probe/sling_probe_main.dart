import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Animation;
import 'package:tehillah/core/logic/modifiers.dart';
import 'package:tehillah/game/scene3d/sling_scene.dart';
import 'package:tehillah/game/scene3d/stage_3d.dart';
import 'package:tehillah/game/sling_controller.dart';
import 'package:tehillah/game/sling_game.dart';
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

  static const List<({double d, double e})> _throws = <({double d, double e})>[
    (d: 0.0, e: 0.5),
    (d: 0.5, e: 0.7),
    (d: -0.6, e: 0.3),
    (d: 0.2, e: 0.9),
    (d: -0.2, e: 0.5),
  ];

  void _ready() {
    debugPrint('SPIKE clips: sling probe ready');
    _controller.start(7);
    _throw();
    _timer = Timer.periodic(const Duration(seconds: 20), (Timer t) => _throw());
  }

  void _throw() {
    final ({double d, double e}) t = _throws[_next % _throws.length];
    _next++;
    final bool sent = _controller.release(direction: t.d, elevation: t.e);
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
          ),
          GameWidget<SlingGame>(game: _game),
        ],
      ),
    );
  }
}
