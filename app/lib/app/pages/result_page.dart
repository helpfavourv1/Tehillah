import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/app/start_play.dart';
import 'package:tehillah/app/verse_intro.dart';
import 'package:tehillah/core/catalog/achievement_catalog.dart';
import 'package:tehillah/core/logic/rating_rules.dart';
import 'package:tehillah/core/models/achievement_def.dart';
import 'package:tehillah/core/models/curated_verse.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/stage_def.dart';
import 'package:tehillah/core/models/verse.dart';
import 'package:tehillah/core/ports/ads_port.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/providers/progress_provider.dart';
import 'package:tehillah/screens/result_screen.dart';
import 'package:tehillah/screens/intro_models.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/widgets/app_chip.dart';

/// After the whistle. The match is already recorded; this page only shows it,
/// offers the way on, and runs the natural-break extras (rating prompt, the
/// interstitial when the player leaves, the rewarded retry).
class ResultPage extends StatefulWidget {
  const ResultPage({required this.args, super.key});

  final ResultArgs args;

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  Verse? _verse;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) {
      return;
    }
    _ready = true;
    final AppServices s = AppScope.of(context);
    final ResultArgs a = widget.args;
    _verse = s.verses.verseFor(
      a.summary.playerWon ? VerseMoment.win : VerseMoment.miss,
      seed: a.summary.config.seed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _afterFirstFrame(s));
  }

  void _afterFirstFrame(AppServices s) {
    if (!mounted) {
      return;
    }
    final ResultArgs a = widget.args;
    for (final String id in a.recorded.newAchievements) {
      s.achievements.acknowledge(id);
    }
    if (a.recorded.newUnlocks.isNotEmpty) {
      s.progress.markUnlocksAnnounced();
    }
    final bool cleared = a.recorded.newLamps.isNotEmpty;
    if (RatingRules.shouldPrompt(s.progress.progress, won: a.summary.playerWon, stageCleared: cleared)) {
      s.progress.markRatingPromptShown();
      unawaited(s.rating.requestReview());
    }
  }

  NavigatorState get _nav => Navigator.of(context);

  void _backToList() {
    final String to = widget.args.returnTo;
    _nav.popUntil((Route<Object?> r) => r.isFirst || r.settings.name == to);
  }

  void _backHome() => _nav.popUntil((Route<Object?> r) => r.isFirst);

  /// A fresh attempt at the same match. Jericho restarts from the run's
  /// round; the Daily challenge keeps its seed because it is the same
  /// challenge for everyone.
  void _again(AppServices s) {
    final MatchConfig config = widget.args.summary.config;
    final MatchConfig next = switch (config.mode) {
      MatchMode.dailyBread => config.copyWith(bonusSelah: 0),
      MatchMode.jericho => PlayFlow.configFor(s, const IntroArgs(mode: MatchMode.jericho)) ?? config,
      _ => config.copyWith(seed: PlayFlow.newSeed(), bonusSelah: 0),
    };
    unawaited(_nav.pushReplacementNamed(
      AppRoutes.match,
      arguments: MatchArgs(config: next, returnTo: widget.args.returnTo, briefing: false),
    ));
  }

  void _nextRound(StageDef stage, int round) {
    final BuildContext context = this.context;
    _backToList();
    startPlay(context, IntroArgs(mode: MatchMode.journey, stageId: stage.id, round: round + 1));
  }

  Future<void> _rewardedRetry(AppServices s, Labels labels) async {
    final RewardResult result = await s.ads.showRewarded();
    if (!mounted) {
      return;
    }
    switch (result) {
      case RewardResult.earned:
        _again(s);
      case RewardResult.dismissed:
        break;
      case RewardResult.unavailable:
        s.feedback.show(labels.l.adRewardUnavailable, tone: FeedbackTone.info);
    }
  }

  List<IntroFact> _earned(Labels labels) {
    final MatchRecorded r = widget.args.recorded;
    return <IntroFact>[
      for (final int id in r.newLamps)
        IntroFact(
          label: labels.l.earnedLamp(labels.stageName(PlayFlow.stageById(id).nameKey)),
          icon: AppIcons.lamp,
          tone: ChipTone.success,
        ),
      for (final String id in r.newAchievements)
        if (AchievementCatalog.byId(id) case final AchievementDef def)
          IntroFact(
            label: labels.l.earnedAchievement(labels.achievementName(def)),
            icon: AppIcons.medal,
            tone: ChipTone.accent,
          ),
      for (final String id in r.newUnlocks)
        IntroFact(label: labels.l.earnedUnlock(labels.unlockName(id)), icon: AppIcons.star),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final ResultArgs a = widget.args;
    final Labels labels = labelsOf(context);
    final MatchConfig config = a.summary.config;
    final bool won = a.summary.playerWon;
    final StageDef? stage = config.stageId == null ? null : PlayFlow.stageById(config.stageId!);
    final bool hasNextRound = won && stage != null && config.round < stage.rounds;
    return ListenableBuilder(
      listenable: s.ads,
      builder: (BuildContext context, Widget? child) {
        final bool offerRetry =
            !won && config.mode == MatchMode.journey && s.ads.value.rewardedReady;
        return ResultScreen(
          labels: labels.result(),
          won: won,
          playerScore: a.summary.finalState.playerScore,
          opponentScore: a.summary.finalState.opponentScore,
          stars: a.recorded.stars,
          earned: _earned(labels),
          verse: _verse == null ? null : verseIntro(context, s, labels, _verse!),
          primaryLabel: won
              ? (hasNextRound ? labels.l.resultNextRound : labels.l.resultContinue)
              : labels.l.commonRetry,
          onPrimary: won
              ? (hasNextRound ? () => _nextRound(stage, config.round) : _backToList)
              : () => _again(s),
          secondaryLabel: won ? labels.l.resultPlayAgain : labels.l.resultBackHome,
          onSecondary: won ? () => _again(s) : _backHome,
          rewardedRetryLabel: offerRetry ? labels.l.adRewardRetry : null,
          onRewardedRetry: offerRetry ? () => unawaited(_rewardedRetry(s, labels)) : null,
          beforeLeave: () async {
            await s.ads.showInterstitial();
          },
        );
      },
    );
  }
}
