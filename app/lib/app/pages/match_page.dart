import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/logic/date_key.dart';
import 'package:tehillah/core/models/kick_record.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/core/ports/audio_port.dart';
import 'package:tehillah/core/ports/haptics_port.dart';
import 'package:tehillah/game/match_controller.dart';
import 'package:tehillah/game/tehillah_game.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/progress_provider.dart';
import 'package:tehillah/screens/match_screen.dart';
import 'package:tehillah/theme/app_theme.dart';

/// Owns one match: the game, the controller, the sounds, and the moment the
/// result is recorded. The result is written exactly once, when the whistle
/// goes; leaving from the pause sheet records nothing.
class MatchPage extends StatefulWidget {
  const MatchPage({required this.args, super.key});

  final MatchArgs args;

  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> {
  TehillahGame? _game;
  MatchController? _controller;
  AppServices? _services;
  int _lastVersion = -1;
  bool _finished = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_game != null) {
      return;
    }
    final AppServices s = AppScope.of(context);
    _services = s;
    final TehillahGame game = TehillahGame(palette: AppTheme.of(context).palette);
    _game = game;
    _controller = MatchController(match: s.match, world: game.scene);
    unawaited(s.audio.stopMenuLoop());
    s.match.start(widget.args.config);
    _lastVersion = s.match.value.version;
    s.match.addListener(_onMatch);
  }

  @override
  void dispose() {
    final AppServices? s = _services;
    if (s != null) {
      s.match.removeListener(_onMatch);
      if (s.settings.value.musicOn) {
        unawaited(s.audio.startMenuLoop());
      }
    }
    _controller?.dispose();
    super.dispose();
  }

  void _onMatch() {
    final AppServices s = _services!;
    final KickRecord? kick = s.match.value.lastKick;
    if (s.match.value.version == _lastVersion || kick == null) {
      return;
    }
    _lastVersion = s.match.value.version;
    if (kick.isGoal) {
      unawaited(s.audio.play(SoundEffect.goal));
      unawaited(s.haptics.play(HapticKind.success));
    } else {
      unawaited(s.audio.play(SoundEffect.save));
      unawaited(s.haptics.play(HapticKind.light));
    }
  }

  void _finish() {
    final AppServices s = _services!;
    if (_finished || !mounted) {
      return;
    }
    final summary = s.match.summary;
    if (summary == null) {
      return;
    }
    _finished = true;
    final MatchConfig config = summary.config;
    final MatchRecorded recorded = s.progress.applyMatch(summary);
    final bool won = summary.playerWon;
    switch (config.mode) {
      case MatchMode.jericho:
        s.progress.applyJericho(round: config.round, won: won);
      case MatchMode.sevenDays:
        s.progress.applySevenDays(todayKey: DateKey.of(DateTime.now()), won: won);
      case MatchMode.dailyBread:
        s.progress.applyDaily(s.daily.value.challenge, won: won, goals: summary.playerGoals);
        s.daily.refreshDay();
      case MatchMode.journey:
      case MatchMode.friendly:
      case MatchMode.watchman:
      case MatchMode.slingAndStone:
        break;
    }
    unawaited(s.audio.play(SoundEffect.whistle));
    unawaited(Navigator.of(context).pushReplacementNamed(
      AppRoutes.result,
      arguments: ResultArgs(summary: summary, recorded: recorded, returnTo: widget.args.returnTo),
    ));
  }

  void _quit() {
    final AppServices s = _services!;
    s.match.abandon();
    Navigator.of(context).popUntil(
      (Route<Object?> r) => r.isFirst || r.settings.name == widget.args.returnTo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final TehillahGame? game = _game;
    final MatchController? controller = _controller;
    if (game == null || controller == null) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: s.settings,
      builder: (BuildContext context, Widget? child) {
        final InputScheme scheme = s.settings.value.inputScheme;
        return MatchScreen(
          labels: labelsOf(context).match(),
          match: s.match,
          controller: controller,
          game: game,
          scheme: scheme,
          onFinished: _finish,
          onQuit: _quit,
          onFlickRejected: () => unawaited(s.haptics.play(HapticKind.error)),
        );
      },
    );
  }
}
