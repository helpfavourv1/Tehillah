import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/catalog/stage_catalog.dart';
import 'package:tehillah/core/logic/progression_rules.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/progress.dart';
import 'package:tehillah/core/models/stage_def.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/journey_map_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// The twelve-stage map. Tapping an open stage starts its suggested round.
class JourneyPage extends StatelessWidget {
  const JourneyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.progress,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final Progress progress = s.progress.progress;
        return JourneyMapScreen(
          labels: labels.journey(),
          stages: <JourneyStageItem>[
            for (final StageDef stage in StageCatalog.stages)
              JourneyStageItem(
                id: stage.id,
                name: labels.stageName(stage.nameKey),
                status: progress.lamps.contains(stage.id)
                    ? StageStatus.cleared
                    : ProgressionRules.stageUnlocked(progress, stage.id)
                        ? StageStatus.open
                        : StageStatus.locked,
                stars: ProgressionRules.stageStars(progress, stage),
                maxStars: stage.rounds * 3,
                roundsCleared: ProgressionRules.roundsCleared(progress, stage),
                rounds: stage.rounds,
                isBoss: stage.isBoss,
              ),
          ],
          onStage: (int id) {
            final StageDef stage = PlayFlow.stageById(id);
            unawaited(Navigator.of(context).pushNamed(
              AppRoutes.intro,
              arguments: IntroArgs(
                mode: MatchMode.journey,
                stageId: id,
                round: ProgressionRules.suggestedRound(progress, stage),
              ),
            ));
          },
          onBack: () => Navigator.of(context).pop(),
          bottom: AdSlot(
            state: s.ads,
            onMetrics: (int widthDp, bool keyboardOpen) {
              s.ads.requestBanner(widthDp);
              s.ads.setKeyboardOpen(keyboardOpen);
            },
            bannerBuilder: s.bannerBuilder,
          ),
        );
      },
    );
  }
}
