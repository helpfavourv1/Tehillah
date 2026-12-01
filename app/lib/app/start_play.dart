import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/logic/progression_rules.dart';
import 'package:tehillah/core/models/match_config.dart';
import 'package:tehillah/providers/app_scope.dart';

/// Starts play at once: the pitch, or the Sling and Stone field, with no
/// screen in between. The line-up card shows over the pitch itself.
void startPlay(BuildContext context, IntroArgs args) {
  final NavigatorState nav = Navigator.of(context);
  final String returnTo = PlayFlow.returnRouteFor(args.mode);
  if (args.mode == MatchMode.slingAndStone) {
    unawaited(nav.pushNamed(AppRoutes.sling, arguments: returnTo));
    return;
  }
  final MatchConfig? config = PlayFlow.configFor(AppScope.of(context), args);
  if (config == null) {
    return;
  }
  unawaited(nav.pushNamed(
    AppRoutes.match,
    arguments: MatchArgs(config: config, returnTo: returnTo),
  ));
}

/// The match the app opens on: the next Journey match, or a friendly once
/// every stage is cleared. Null only if no match can be built.
MatchArgs? kickoffArgs(AppServices s) {
  final IntroArgs next = PlayFlow.continueArgs(s.progress.progress);
  final MatchConfig? config = PlayFlow.configFor(s, next);
  if (config == null) {
    return null;
  }
  return MatchArgs(config: config, returnTo: AppRoutes.home);
}
