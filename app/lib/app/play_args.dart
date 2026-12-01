import 'package:tehillah/core/logic/progression_rules.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/providers/progress_provider.dart';

/// What to play: a mode, and for Journey the stage and round.
final class IntroArgs {
  const IntroArgs({required this.mode, this.stageId, this.round});

  final MatchMode mode;
  final int? stageId;
  final int? round;
}

/// A match to play and the route to come back to when it is over.
final class MatchArgs {
  const MatchArgs({required this.config, required this.returnTo, this.briefing = true});

  final MatchConfig config;
  final String returnTo;

  /// Whether the line-up card shows before the first kick. A replay of the
  /// same match skips it.
  final bool briefing;
}

/// A finished match, already recorded, on its way to the result screen.
final class ResultArgs {
  const ResultArgs({
    required this.summary,
    required this.recorded,
    required this.returnTo,
  });

  final MatchSummary summary;
  final MatchRecorded recorded;
  final String returnTo;
}
