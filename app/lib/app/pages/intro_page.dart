import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/catalog/ball_catalog.dart';
import 'package:tehillah/core/catalog/gear_catalog.dart';
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/core/logic/reward_rules.dart';
import 'package:tehillah/core/models/ball_def.dart';
import 'package:tehillah/core/models/gear_def.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/stage_def.dart';
import 'package:tehillah/core/ports/ads_port.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/screens/stage_intro_screen.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/widgets/app_chip.dart';

/// The page before any play: opponent, rules, loadout, and Start.
class IntroPage extends StatefulWidget {
  const IntroPage({required this.args, super.key});

  final IntroArgs args;

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _IntroPageState extends State<IntroPage> {
  MatchConfig? _config;
  bool _ready = false;
  bool _extraSelah = false;

  bool get _isSling => widget.args.mode == MatchMode.slingAndStone;

  String get _returnTo =>
      widget.args.mode == MatchMode.journey ? AppRoutes.journey : AppRoutes.modes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready) {
      _ready = true;
      _config = PlayFlow.configFor(AppScope.of(context), widget.args);
    }
  }

  void _start(AppServices s) {
    final NavigatorState nav = Navigator.of(context);
    if (_isSling) {
      unawaited(nav.pushNamed(AppRoutes.sling, arguments: _returnTo));
      return;
    }
    final MatchConfig? base = _config;
    if (base == null) {
      return;
    }
    final MatchConfig config = base.copyWith(
      loadout: s.loadout.value.selected,
      seed: PlayFlow.newSeed(),
    );
    unawaited(nav.pushNamed(
      AppRoutes.match,
      arguments: MatchArgs(
        config: _extraSelah ? RewardRules.withExtraSelah(config) : config,
        returnTo: _returnTo,
      ),
    ));
  }

  Future<void> _watchForSelah(AppServices s, Labels labels) async {
    final RewardResult result = await s.ads.showRewarded();
    if (!mounted) {
      return;
    }
    switch (result) {
      case RewardResult.earned:
        setState(() => _extraSelah = true);
      case RewardResult.dismissed:
        break;
      case RewardResult.unavailable:
        s.feedback.show(labels.l.adRewardUnavailable, tone: FeedbackTone.info);
    }
  }

  List<IntroFact> _facts(Labels labels, MatchConfig? config, StageDef? stage) {
    return <IntroFact>[
      if (stage != null && stage.isBoss)
        IntroFact(label: labels.l.journeyBoss, icon: AppIcons.medal, tone: ChipTone.warning),
      if (config != null && config.wind != 0)
        IntroFact(label: labels.l.factWind, icon: AppIcons.info),
      if (config != null && config.kicksPerSide != 5)
        IntroFact(label: labels.l.factKicks(config.kicksPerSide), icon: AppIcons.ball),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final MatchMode mode = widget.args.mode;
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.loadout, s.ads]),
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final MatchConfig? config = _config;
        final int? stageId = widget.args.stageId;
        final StageDef? stage = stageId == null ? null : PlayFlow.stageById(stageId);
        final BallDef? ball = BallCatalog.byId(s.loadout.value.selected.ballId);
        final String? gearId = s.loadout.value.selected.gearId;
        final GearDef? gear = gearId == null ? null : GearCatalog.byId(gearId);
        final String? roundLabel = switch (mode) {
          MatchMode.journey when stage != null && config != null =>
            labels.l.modeValueRound(config.round, stage.rounds),
          MatchMode.jericho when config != null =>
            labels.l.modeValueRound(config.round, ModeRules.jerichoRounds),
          MatchMode.sevenDays when config != null =>
            labels.l.modeValueDay(config.round, ModeRules.sevenDaysLength),
          _ => null,
        };
        final bool offerSelah = !_isSling &&
            !_extraSelah &&
            config != null &&
            mode != MatchMode.watchman &&
            RewardRules.canOfferExtraSelah(config) &&
            s.ads.value.rewardedReady;
        return StageIntroScreen(
          labels: labels.stageIntro(),
          title: stage != null ? labels.stageName(stage.nameKey) : labels.modeName(mode),
          roundLabel: roundLabel,
          opponentName: config?.opponent.name,
          opponentTeam: config?.opponent.team,
          rules: labels.modeRules(mode),
          facts: _facts(labels, config, stage),
          ballName: ball == null ? '' : labels.ballName(ball),
          gearName: gear == null ? null : labels.gearName(gear),
          rewardLabel: offerSelah ? labels.l.adRewardExtraSelah : null,
          onReward: offerSelah ? () => unawaited(_watchForSelah(s, labels)) : null,
          onStart: () => _start(s),
          onChangeLoadout: () => unawaited(Navigator.of(context).pushNamed(AppRoutes.loadout)),
          onBack: () => Navigator.of(context).pop(),
        );
      },
    );
  }
}
