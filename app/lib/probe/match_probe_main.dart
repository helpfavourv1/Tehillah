import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/widgets.dart' hide Animation;
import 'package:tehillah/core/models/kick_record.dart';
import 'package:tehillah/core/models/match_side.dart';
import 'package:tehillah/core/models/shot_outcome.dart';
import 'package:tehillah/core/models/shot_params.dart';
import 'package:tehillah/game/scene3d/match_stage.dart';
import 'package:tehillah/game/tehillah_game.dart';
import 'package:tehillah/theme/tokens.dart';

/// CI probe, never shipped: the real 3D stage under the real game layer,
/// playing a fixed loop of kicks so the emulator screenshots show every phase.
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
  late final TehillahGame _game = TehillahGame(palette: AppPalette.light, flatRig: false);
  Timer? _timer;
  int _next = 0;

  static const List<KickRecord> _kicks = <KickRecord>[
    KickRecord(
      side: MatchSide.player,
      round: 1,
      params: ShotParams(direction: 0.6, elevation: 0.7, power: 0.6, curve: 0),
      outcome: ShotOutcome(ShotResult.goal, KeeperDive.leftLow),
    ),
    KickRecord(
      side: MatchSide.player,
      round: 2,
      params: ShotParams(direction: -0.5, elevation: 0.2, power: 0.8, curve: 0),
      outcome: ShotOutcome(ShotResult.saved, KeeperDive.leftLow),
    ),
    KickRecord(
      side: MatchSide.opponent,
      round: 1,
      params: ShotParams(direction: 0.1, elevation: 0.9, power: 0.5, curve: 0),
      outcome: ShotOutcome(ShotResult.saved, KeeperDive.centerHigh),
    ),
    KickRecord(
      side: MatchSide.opponent,
      round: 2,
      params: ShotParams(direction: -0.8, elevation: 0.6, power: 0.7, curve: 0),
      outcome: ShotOutcome(ShotResult.goal, KeeperDive.rightHigh),
    ),
  ];

  void _ready() {
    debugPrint('SPIKE clips: probe ready');
    _timer = Timer.periodic(const Duration(seconds: 20), (Timer t) {
      _game.scene.play(_kicks[_next % _kicks.length]);
      _next++;
    });
    _game.scene.play(_kicks[0]);
    _next = 1;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          MatchStage(
            world: _game.scene,
            backdrop: const Color(0xFF101418),
            onUnavailable: () => debugPrint('SPIKE FAILED: 3D unavailable'),
            onReady: _ready,
            loadTimeout: const Duration(minutes: 3),
          ),
          GameWidget<TehillahGame>(game: _game),
        ],
      ),
    );
  }
}
