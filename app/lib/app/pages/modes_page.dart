import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/app/start_play.dart';
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/progress.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/modes_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// Every mode, with the way into each and, for locked ones, how to open it.
class ModesPage extends StatelessWidget {
  const ModesPage({super.key});

  String? _value(Labels labels, MatchMode mode, Progress p) {
    switch (mode) {
      case MatchMode.jericho:
        return labels.l.modeValueRound(PlayFlow.jerichoRound(p), ModeRules.jerichoRounds);
      case MatchMode.sevenDays:
        if (p.sevenDaysStart == null) {
          return null;
        }
        return labels.l.modeValueDay(PlayFlow.sevenDaysDay(p, DateTime.now()), ModeRules.sevenDaysLength);
      case MatchMode.slingAndStone:
        return p.slingBest == 0 ? null : labels.l.modeValueStars(p.slingBest);
      case MatchMode.journey:
      case MatchMode.friendly:
      case MatchMode.watchman:
      case MatchMode.dailyBread:
        return null;
    }
  }

  String? _lockedHint(Labels labels, MatchMode mode) {
    if (mode == MatchMode.sevenDays) {
      return labels.l.modeLockedSevenDays;
    }
    final int? stage = ModeRules.unlockStage(mode);
    if (stage == null) {
      return null;
    }
    return labels.l.modeLockedStage(labels.stageName(PlayFlow.stageById(stage).nameKey));
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.progress,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final Progress progress = s.progress.progress;
        return ModesScreen(
          labels: labels.modes(),
          entries: <ModeEntry>[
            for (final MatchMode mode in MatchMode.values)
              ModeEntry(
                mode: mode,
                name: labels.modeName(mode),
                subtitle: labels.modeSubtitle(mode),
                unlocked: ModeRules.isUnlocked(mode, progress),
                value: _value(labels, mode, progress),
                lockedHint:
                    ModeRules.isUnlocked(mode, progress) ? null : _lockedHint(labels, mode),
              ),
          ],
          onSelect: (MatchMode mode) {
            if (!ModeRules.isUnlocked(mode, progress)) {
              return;
            }
            final NavigatorState nav = Navigator.of(context);
            switch (mode) {
              case MatchMode.journey:
                unawaited(nav.pushNamed(AppRoutes.journey));
              case MatchMode.dailyBread:
                unawaited(nav.pushNamed(AppRoutes.daily));
              case MatchMode.friendly:
              case MatchMode.watchman:
              case MatchMode.jericho:
              case MatchMode.sevenDays:
              case MatchMode.slingAndStone:
                startPlay(context, IntroArgs(mode: mode));
            }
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
