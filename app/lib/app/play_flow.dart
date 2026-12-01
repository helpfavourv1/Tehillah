import 'dart:math' as math;

import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/catalog/stage_catalog.dart';
import 'package:tehillah/core/logic/date_key.dart';
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/core/logic/progression_rules.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/core/models/opponent_def.dart';
import 'package:tehillah/core/models/progress.dart';
import 'package:tehillah/core/models/stage_def.dart';
import 'package:tehillah/providers/app_scope.dart';

/// Turns "the player chose this mode" into a concrete match.
abstract final class PlayFlow {
  /// A fresh seed for a match that is not the Daily challenge.
  static int newSeed() => DateTime.now().microsecondsSinceEpoch & 0x7fffffff;

  static StageDef stageById(int id) =>
      StageCatalog.stages.firstWhere((StageDef s) => s.id == id);

  /// Opponents the player has reached: every opponent of an open stage.
  static List<OpponentDef> metOpponents(Progress progress) => <OpponentDef>[
        for (final StageDef s in StageCatalog.stages)
          if (ProgressionRules.stageUnlocked(progress, s.id)) ...s.opponents,
      ];

  /// The one opponent of a Jericho run: the boss of the Jericho Plain stage.
  static OpponentDef jerichoOpponent() => stageById(5).opponents.last;

  /// The Seven Days day for [now]. Before the week starts it is day 1. After
  /// the week ends the themes keep cycling, but nothing more is recorded.
  static int sevenDaysDay(Progress progress, DateTime now) {
    final String? start = progress.sevenDaysStart;
    if (start == null) {
      return 1;
    }
    final String today = DateKey.of(now);
    final int? day = ModeRules.sevenDaysDay(start, today);
    if (day != null) {
      return day;
    }
    final int n = DateKey.daysBetween(start, today);
    return n % ModeRules.sevenDaysLength + 1;
  }

  /// The round Jericho plays next.
  static int jerichoRound(Progress progress) {
    final int r = ProgressionRules.nextJerichoRound(progress);
    return r > ModeRules.jerichoRounds ? 1 : r;
  }

  /// What "play" means right now: the next Journey match, or a friendly once
  /// every stage is cleared.
  static IntroArgs continueArgs(Progress progress) {
    final next = ProgressionRules.nextJourneyMatch(progress);
    if (next == null) {
      return const IntroArgs(mode: MatchMode.friendly);
    }
    return IntroArgs(mode: MatchMode.journey, stageId: next.stage.id, round: next.round);
  }

  /// Where a finished or abandoned match of [mode] comes back to.
  static String returnRouteFor(MatchMode mode) =>
      mode == MatchMode.journey ? AppRoutes.journey : AppRoutes.modes;

  /// The match for [args], or null for a mode that is not a plain match
  /// (Sling and Stone, Daily Bread, or a Journey stage that does not exist).
  static MatchConfig? configFor(AppServices s, IntroArgs args, {DateTime? now}) {
    final Progress progress = s.progress.progress;
    final DateTime clock = now ?? DateTime.now();
    final int seed = newSeed();
    final math.Random pick = math.Random(seed);
    final loadout = s.loadout.value.selected;
    switch (args.mode) {
      case MatchMode.journey:
        final int? id = args.stageId;
        if (id == null) {
          return null;
        }
        final StageDef stage = stageById(id);
        final int round = (args.round ?? ProgressionRules.suggestedRound(progress, stage))
            .clamp(1, stage.rounds);
        return ModeRules.journey(stage: stage, round: round, loadout: loadout, seed: seed);
      case MatchMode.friendly:
        final List<OpponentDef> met = metOpponents(progress);
        return ModeRules.friendly(
          opponent: met[pick.nextInt(met.length)],
          loadout: loadout,
          seed: seed,
        );
      case MatchMode.watchman:
        final List<OpponentDef> met = metOpponents(progress);
        return ModeRules.watchman(
          opponent: met[pick.nextInt(met.length)],
          loadout: loadout,
          seed: seed,
        );
      case MatchMode.jericho:
        return ModeRules.jericho(
          opponent: jerichoOpponent(),
          round: jerichoRound(progress),
          loadout: loadout,
          seed: seed,
        );
      case MatchMode.sevenDays:
        final int day = sevenDaysDay(progress, clock);
        return ModeRules.sevenDays(
          day: day,
          opponent: StageCatalog.stages[day - 1].opponents.first,
          loadout: loadout,
          seed: seed,
        );
      case MatchMode.slingAndStone:
      case MatchMode.dailyBread:
        return null;
    }
  }
}
