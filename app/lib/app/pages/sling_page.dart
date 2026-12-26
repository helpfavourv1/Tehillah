import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/stage_failed.dart';
import 'package:tehillah/core/logic/modifiers.dart';
import 'package:tehillah/core/ports/ads_port.dart';
import 'package:tehillah/game/sling_controller.dart';
import 'package:tehillah/game/scene3d/sling_scene.dart';
import 'package:tehillah/game/scene3d/stage_3d.dart';
import 'package:tehillah/game/sling_game.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/screens/sling_screen.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/widgets/stage_loading.dart';

/// Sling and Stone. A round is recorded only when the player moves on from the
/// end panel; leaving from the pause sheet records nothing.
class SlingPage extends StatefulWidget {
  const SlingPage({required this.returnTo, super.key});

  final String returnTo;

  @override
  State<SlingPage> createState() => _SlingPageState();
}

class _SlingPageState extends State<SlingPage> {
  SlingGame? _game;
  SlingController? _controller;
  AppServices? _services;
  bool _stageFailed = false;
  int _stageAttempt = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_game != null) {
      return;
    }
    final AppServices s = AppScope.of(context);
    _services = s;
    final SlingGame game = SlingGame(palette: AppTheme.of(context).palette);
    game.scene.windupSeconds = SlingScene.windupSeconds;
    _game = game;
    final SlingController controller = SlingController(
      world: game.scene,
      mods: Modifiers.fromLoadout(s.loadout.value.selected),
    );
    _controller = controller;
    unawaited(s.audio.stopMenuLoop());
    controller.start(PlayFlow.newSeed());
  }

  @override
  void dispose() {
    final AppServices? s = _services;
    if (s != null && s.settings.value.musicOn) {
      unawaited(s.audio.startMenuLoop());
    }
    _controller?.dispose();
    super.dispose();
  }

  void _leave() {
    Navigator.of(context).popUntil(
      (Route<Object?> r) => r.isFirst || r.settings.name == widget.returnTo,
    );
  }

  Future<bool> _watchForStones(AppServices s, String unavailable) async {
    final RewardResult result = await s.ads.showRewarded();
    if (!mounted) {
      return false;
    }
    switch (result) {
      case RewardResult.earned:
        return _controller?.addExtraStones() ?? false;
      case RewardResult.dismissed:
        return false;
      case RewardResult.unavailable:
        s.feedback.show(unavailable, tone: FeedbackTone.info);
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final SlingGame? game = _game;
    final SlingController? controller = _controller;
    if (game == null || controller == null) {
      return const SizedBox.shrink();
    }
    if (_stageFailed) {
      return StageFailed(
        onRetry: () => setState(() {
          _stageFailed = false;
          _stageAttempt++;
        }),
      );
    }
    return ListenableBuilder(
      listenable: s.ads,
      builder: (BuildContext context, Widget? child) {
        final String unavailable = labelsOf(context).l.adRewardUnavailable;
        return SlingScreen(
          labels: labelsOf(context).sling(),
          controller: controller,
          game: game,
          stage: Stage3D(
            key: ValueKey<int>(_stageAttempt),
            create: () => SlingScene.obtain(game.scene, palette: AppTheme.of(context).palette),
            backdrop: AppTheme.of(context).palette.bgPrimary,
            loading: StageLoading(label: labelsOf(context).l.stageLoading),
            onFailed: () => setState(() => _stageFailed = true),
          ),
          onPlayAgain: (int stars) {
            s.progress.applySling(stars: stars);
            controller.start(PlayFlow.newSeed());
          },
          onLeave: (int stars) {
            s.progress.applySling(stars: stars);
            _leave();
          },
          onQuit: _leave,
          onWatchForStones: s.ads.value.rewardedReady
              ? () => _watchForStones(s, unavailable)
              : null,
        );
      },
    );
  }
}
