import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/app/stage_failed.dart';
import 'package:tehillah/core/logic/commentary_rules.dart';
import 'package:tehillah/core/logic/date_key.dart';
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/core/logic/reward_rules.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/core/models/stage_def.dart';
import 'package:tehillah/core/ports/ads_port.dart';
import 'package:tehillah/core/ports/audio_port.dart';
import 'package:tehillah/core/ports/haptics_port.dart';
import 'package:tehillah/game/match_controller.dart';
import 'package:tehillah/game/match_world.dart' show MatchCue;
import 'package:tehillah/game/scene3d/match_stage.dart';
import 'package:tehillah/game/tehillah_game.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/providers/progress_provider.dart';
import 'package:tehillah/screens/kickoff_banner.dart';
import 'package:tehillah/screens/match_screen.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/widgets/app_chip.dart';
import 'package:tehillah/widgets/stage_loading.dart';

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
  bool _finished = false;
  late MatchConfig _config = widget.args.config;
  late bool _briefing = widget.args.briefing;

  /// True once the 3D pitch is drawn (or the flat one has taken over). The
  /// kickoff timer and the start tap wait for it, so the card never runs out
  /// over a blank screen.
  bool _stageReady = false;
  bool _stageFailed = false;
  int _stageAttempt = 0;
  bool _extraSelah = false;
  bool _rewarding = false;
  late final CommentaryScript _commentary = CommentaryScript(seed: widget.args.config.seed);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_game != null) {
      return;
    }
    final AppServices s = AppScope.of(context);
    _services = s;
    final TehillahGame game = TehillahGame(palette: AppTheme.of(context).palette);
    game.appearanceSeed = _config.seed;
    _game = game;
    _controller = MatchController(match: s.match, world: game.scene);
    unawaited(s.audio.stopMenuLoop());
    s.match.start(_config);
    game.scene.onCue = _onCue;
    if (s.settings.value.soundOn) {
      unawaited(s.audio.startCrowdLoop());
    }
  }

  @override
  void dispose() {
    final AppServices? s = _services;
    if (s != null) {
      unawaited(s.audio.stopCrowdLoop());
      unawaited(s.commentary.stop());
      if (s.settings.value.musicOn) {
        unawaited(s.audio.startMenuLoop());
      }
    }
    _controller?.dispose();
    super.dispose();
  }

  void _say(CommentaryMoment moment) {
    if (!mounted) {
      return;
    }
    final AppServices s = _services!;
    final Locale locale = Localizations.localeOf(context);
    final String? tag = CommentaryVoice.tagFor(locale.languageCode);
    if (tag == null) {
      return;
    }
    final String line = _commentary.next(labelsOf(context).commentary(), moment);
    unawaited(s.commentary.speak(line, languageTag: tag));
  }

  void _onCue(MatchCue cue) {
    final AppServices s = _services!;
    switch (cue) {
      case MatchCue.whistle:
        unawaited(s.audio.play(SoundEffect.whistle));
        _say(CommentaryMoment.kickoff);
      case MatchCue.strike:
        unawaited(s.audio.play(SoundEffect.kick));
      case MatchCue.goal:
        unawaited(s.audio.play(SoundEffect.net));
        unawaited(s.audio.play(SoundEffect.goal));
        unawaited(s.haptics.play(HapticKind.success));
        _say(CommentaryMoment.goal);
      case MatchCue.saved:
        unawaited(s.audio.play(SoundEffect.glove));
        unawaited(s.audio.play(SoundEffect.save));
        unawaited(s.haptics.play(HapticKind.light));
        _say(CommentaryMoment.saved);
      case MatchCue.post:
        unawaited(s.audio.play(SoundEffect.post));
        unawaited(s.audio.play(SoundEffect.miss));
        unawaited(s.haptics.play(HapticKind.light));
        _say(CommentaryMoment.post);
      case MatchCue.wide:
        unawaited(s.audio.play(SoundEffect.miss));
        unawaited(s.haptics.play(HapticKind.light));
        _say(CommentaryMoment.wide);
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

  /// The stage can report back while it is still being built (when 3D is
  /// unavailable it does so at once), so the change waits for the frame to end.
  void _markStageReady() {
    if (_stageReady || !mounted) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted && !_stageReady) {
        setState(() => _stageReady = true);
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void _kickOff() {
    if (!_briefing || !mounted || !_stageReady) {
      return;
    }
    setState(() => _briefing = false);
    _controller?.resume();
  }

  Future<void> _watchForSelah(AppServices s, Labels labels) async {
    if (_rewarding) {
      return;
    }
    setState(() => _rewarding = true);
    final RewardResult result = await s.ads.showRewarded();
    if (!mounted) {
      return;
    }
    switch (result) {
      case RewardResult.earned:
        _extraSelah = true;
        _config = RewardRules.withExtraSelah(_config);
        s.match.start(_config);
      case RewardResult.dismissed:
        break;
      case RewardResult.unavailable:
        s.feedback.show(labels.l.adRewardUnavailable, tone: FeedbackTone.info);
    }
    setState(() => _rewarding = false);
  }

  List<KickoffFact> _facts(Labels labels, StageDef? stage) {
    return <KickoffFact>[
      if (stage != null && stage.isBoss)
        KickoffFact(label: labels.l.journeyBoss, icon: AppIcons.medal, tone: ChipTone.warning),
      if (_config.wind != 0) KickoffFact(label: labels.l.factWind, icon: AppIcons.info),
      if (_config.kicksPerSide != 5)
        KickoffFact(label: labels.l.factKicks(_config.kicksPerSide), icon: AppIcons.ball),
    ];
  }

  Widget _kickoff(AppServices s, Labels labels) {
    final MatchMode mode = _config.mode;
    final int? stageId = _config.stageId;
    final StageDef? stage = stageId == null ? null : PlayFlow.stageById(stageId);
    final String? roundLabel = switch (mode) {
      MatchMode.journey when stage != null => labels.l.modeValueRound(_config.round, stage.rounds),
      MatchMode.jericho => labels.l.modeValueRound(_config.round, ModeRules.jerichoRounds),
      MatchMode.sevenDays => labels.l.modeValueDay(_config.round, ModeRules.sevenDaysLength),
      _ => null,
    };
    final bool offerSelah = !_extraSelah &&
        mode != MatchMode.watchman &&
        RewardRules.canOfferExtraSelah(_config) &&
        s.ads.value.rewardedReady;
    final bool quick = mode == MatchMode.journey || mode == MatchMode.friendly;
    return KickoffBanner(
      labels: labels.kickoff(),
      title: stage != null ? labels.stageName(stage.nameKey) : labels.modeName(mode),
      roundLabel: roundLabel,
      opponentName: _config.opponent.name,
      opponentTeam: _config.opponent.team,
      facts: _facts(labels, stage),
      rules: quick ? const <String>[] : labels.modeRules(mode),
      rewardLabel: offerSelah ? labels.l.adRewardExtraSelah : null,
      onReward: offerSelah ? () => unawaited(_watchForSelah(s, labels)) : null,
      autoStartAfter: quick
          ? (offerSelah ? const Duration(seconds: 6) : const Duration(milliseconds: 2400))
          : null,
      holdTimer: _rewarding || !_stageReady,
      pitchReady: _stageReady,
      onStart: _kickOff,
    );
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
    if (_stageFailed) {
      return StageFailed(
        onRetry: () => setState(() {
          _stageFailed = false;
          _stageAttempt++;
        }),
      );
    }
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.settings, s.ads]),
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
          overlay: _briefing ? _kickoff(s, labelsOf(context)) : null,
          stage: MatchStage(
            key: ValueKey<int>(_stageAttempt),
            world: game.scene,
            backdrop: AppTheme.of(context).palette.bgPrimary,
            loading: StageLoading(label: labelsOf(context).l.stageLoading),
            onReady: _markStageReady,
            onFailed: () => setState(() => _stageFailed = true),
          ),
        );
      },
    );
  }
}
