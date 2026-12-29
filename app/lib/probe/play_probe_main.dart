// CI-only: boots the real app and plays it with synthetic touches: the kickoff
// card and loading view, a full match to the result screen, the interstitial on
// leaving, the Rewards entries on Home and Settings, and a Sling and Stone round.
// Each stop logs `SPIKE shot: <name>`; tools/emulator_probe.sh (PROBE_SYNC=1)
// takes a screenshot at every such line, and presses Back after `ad-` shots to
// close a test ad.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tehillah/app/app.dart';
import 'package:tehillah/app/boot.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/scene3d/figure_rig.dart';
import 'package:tehillah/game/scene3d/kit_library.dart';
import 'package:tehillah/game/scene3d/match_scene.dart';
import 'package:tehillah/game/tuning.dart';

/// Which opponent shirt this run looks at (null keeps the match's own pick).
const int? _shirt = null;

Future<void> main() async {
  KitLibrary.forcedShirt = _shirt;
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final Boot started = await boot();
  runApp(TehillahApp(services: started.services, errors: started.errors));
  unawaited(_drive());
}

int _nextPointer = 100;

NavigatorState? _navigator() {
  NavigatorState? found;
  void visit(Element element) {
    if (found != null) {
      return;
    }
    if (element is StatefulElement && element.state is NavigatorState) {
      found = element.state as NavigatorState;
      return;
    }
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return found;
}

/// The name of the route on top, without changing anything.
String? _topRoute() {
  String? name;
  _navigator()?.popUntil((Route<Object?> r) {
    name = r.settings.name;
    return true;
  });
  return name;
}

Future<void> _pause(double seconds) =>
    Future<void>.delayed(Duration(milliseconds: (seconds * 1000).round()));

Future<void> _shot(String name, {double settle = 3}) async {
  await _pause(settle);
  debugPrint('SPIKE shot: $name');
  await _pause(4);
}

Size _screen() {
  final ui.FlutterView view = WidgetsBinding.instance.platformDispatcher.views.first;
  return view.physicalSize / view.devicePixelRatio;
}

void _send(PointerEvent event) => GestureBinding.instance.handlePointerEvent(event);

Future<void> _tap(Offset at) async {
  final int id = _nextPointer++;
  _send(PointerDownEvent(pointer: id, position: at));
  await _pause(0.08);
  _send(PointerUpEvent(pointer: id, position: at));
}

/// Press at [from], drag to [to] over [drag] seconds, hold for [hold] seconds
/// (the power charges), then lift.
Future<void> _drag(Offset from, Offset to, {double drag = 0.4, double hold = 0.9, bool burst = false}) async {
  final int id = _nextPointer++;
  _send(PointerDownEvent(pointer: id, position: from));
  const int steps = 8;
  Offset last = from;
  for (int i = 1; i <= steps; i++) {
    final Offset next = Offset.lerp(from, to, i / steps)!;
    _send(PointerMoveEvent(pointer: id, position: next, delta: next - last));
    last = next;
    await _pause(drag / steps);
  }
  await _pause(hold);
  if (burst) {
    debugPrint('SPIKE burst: about to release');
    await _pause(0.3);
  }
  _send(PointerUpEvent(pointer: id, position: to));
}

/// The centre of the visible text [text], or null when none is on screen and
/// reachable by a touch.
Offset? _find(String text) {
  Offset? found;
  void visit(Element element) {
    if (found != null) {
      return;
    }
    final Widget w = element.widget;
    if (w is Text && w.data == text) {
      final RenderObject? ro = element.renderObject;
      if (ro is RenderBox && ro.attached && ro.hasSize) {
        final Offset centre = ro.localToGlobal(ro.size.center(Offset.zero));
        final HitTestResult result = HitTestResult();
        WidgetsBinding.instance.hitTestInView(
          result,
          centre,
          WidgetsBinding.instance.platformDispatcher.views.first.viewId,
        );
        if (result.path.any((HitTestEntry e) => identical(e.target, ro))) {
          found = centre;
          return;
        }
      }
    }
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return found;
}

Future<bool> _tapText(String text) async {
  final Offset? at = _find(text);
  if (at == null) {
    debugPrint('SPIKE play: no "$text" on screen');
    return false;
  }
  await _tap(at);
  return true;
}

/// Taps [text], scrolling the screen's list down a few times to bring it into view.
Future<bool> _tapTextScrolling(String text) async {
  final Size s = _screen();
  for (int i = 0; i < 6; i++) {
    if (_find(text) != null) {
      return _tapText(text);
    }
    await _drag(Offset(s.width * 0.5, s.height * 0.6), Offset(s.width * 0.5, s.height * 0.2), hold: 0.1);
    await _pause(1);
  }
  debugPrint('SPIKE play: no "$text" on screen after scrolling');
  return false;
}

/// How much slower the match runs, so a screenshot burst can catch the poses.
const double _slow = 1;

Future<void> _kick(Size s, int i) async {
  // Aim: press on the ball (found with the game's own projection, so it works
  // in any orientation), drag toward a goal corner, lift.
  final PitchProjection proj = PitchProjection.fit(s.width, s.height);
  final ScreenPoint? ball = proj.project(0, 0, Tuning.spotDistance);
  final ScreenRect goal = proj.goalRect;
  final Offset from = ball == null ? Offset(s.width * 0.5, s.height * 0.66) : Offset(ball.x, ball.y);
  final double gx = goal.left + (goal.right - goal.left) * (i.isEven ? 0.8 : 0.2);
  final double gy = goal.top + (goal.bottom - goal.top) * 0.4;
  await _drag(from, Offset(gx, gy), burst: i < 4);
  await _pause(2.5 * _slow);
  if (_topRoute() == AppRoutes.result) {
    return;
  }
  // If the opponent is shooting, a tap in the goal is the dive.
  debugPrint('SPIKE burst: dive tap');
  await _tap(Offset(goal.left + (goal.right - goal.left) * (i.isEven ? 0.3 : 0.7), (goal.top + goal.bottom) / 2));
  await _pause(3.5 * _slow);
}

/// Shows each clip at fixed times, so the pictures show what the figure does
/// at each moment and not what the match happened to be doing.
Future<void> _poseSeries() async {
  const List<(String, double, String, double)> steps = <(String, double, String, double)>[
    ('victory', 0.0, 'gk_idle', 1.0),
    ('penalty_kick', 0.0, 'gk_idle', 0.0),
    ('penalty_kick', 0.6, 'gk_idle', 0.4),
    ('penalty_kick', 0.7, 'gk_idle', 0.9),
    ('penalty_kick', 0.7333, 'gk_dive', 1.5),
    ('penalty_kick', 0.77, 'gk_dive', 2.2),
    ('victory', 1.5, 'gk_catch', 0.8),
    ('defeat', 1.5, 'gk_block', 0.8),
  ];
  // Wait for the pitch to finish preparing, then for the kick-off card to go.
  for (int tries = 0; tries < 100 && _find('Tap to kick off') == null; tries++) {
    await _pause(2);
  }
  for (int tries = 0; tries < 15 && _find('Tap to kick off') != null; tries++) {
    await _tapText('Tap to kick off');
    await _pause(3);
  }
  for (int i = 0; i < steps.length; i++) {
    final (String, double, String, double) st = steps[i];
    MatchScene.debugHold = (shooter: st.$1, shooterTime: st.$2, keeper: st.$3, keeperTime: st.$4);
    await _shot('pose-$i-${st.$1}-${st.$2}-${st.$3}-${st.$4}', settle: 5);
  }
  for (final double dx in <double>[-1.6248, -0.8, 0.8]) {
    MatchScene.debugDx = dx;
    MatchScene.debugHold = (shooter: 'penalty_kick', shooterTime: 0.7333, keeper: 'gk_idle', keeperTime: 0.5);
    await _shot('dx-$dx', settle: 5);
  }
  MatchScene.debugDx = 0;
  MatchScene.debugHold = null;
  await _pause(1);
}

bool _resultShown() =>
    _find('Play again') != null || _find('Back home') != null || _find('Next round') != null;

Future<void> _drive() async {
  debugPrint('SPIKE clips: probe ready');
  await _shot('load-early', settle: 1);
  await _pause(25);
  await _shot('load-late', settle: 0);
  final Size s = _screen();
  await _tapText('Tap to kick off');
  await _shot('after-first-tap', settle: 2);
  await _tapText('Tap to kick off');
  await _pause(4);

  await _poseSeries();

  // Play to the result screen, in slow motion so each pose can be caught.
  for (int i = 0; i < 60 && !_resultShown(); i++) {
    await _kick(s, i);
    if (i % 4 == 3) {
      await _shot('kick-$i', settle: 0);
    }
  }
  debugPrint('SPIKE play: top route is ${_topRoute()}');
  await _shot('result');
  final bool retryOffered = _find('Watch an ad to retry this match') != null;
  debugPrint('SPIKE play: retry offered: $retryOffered');
  if (retryOffered) {
    await _shot('result-retry-offer', settle: 0);
  }
  // Leaving the result screen shows an interstitial.
  final bool left = await _tapTextScrolling('Play again') ||
      await _tapTextScrolling('Continue') ||
      await _tapTextScrolling('Next round') ||
      await _tapTextScrolling('Back home');
  debugPrint('SPIKE play: left result: $left');
  await _pause(6);
  await _shot('ad-interstitial', settle: 0);
  await _pause(22);
  await _shot('after-interstitial', settle: 0);
  // A second match: the 3D pitch must come back at once, not load again.
  _navigator()?.popUntil((Route<Object?> r) => r.isFirst);
  await _pause(3);
  final bool started = await _tapText('Continue: Garden');
  debugPrint('SPIKE rematch: play tapped $started, route ${_topRoute()}');
  final Stopwatch wait = Stopwatch()..start();
  while (wait.elapsed < const Duration(seconds: 150) && _find('Tap to kick off') == null) {
    await _pause(2);
  }
  debugPrint('SPIKE rematch: kick-off card ready after ${wait.elapsed.inSeconds} s: ${_find('Tap to kick off') != null}');
  await _shot('rematch-ready', settle: 0);

  // Rewards from Home and from Settings.
  _navigator()?.popUntil((Route<Object?> r) => r.isFirst);
  await _pause(2);
  final bool onHome = await _tapTextScrolling('Rewards');
  debugPrint('SPIKE play: rewards tapped on home: $onHome');
  await _shot('rewards-from-home');
  _navigator()?.popUntil((Route<Object?> r) => r.isFirst);
  unawaited(_navigator()?.pushNamed(AppRoutes.settings));
  await _pause(3);
  final bool inSettings = await _tapTextScrolling('Rewards');
  debugPrint('SPIKE play: rewards tapped in settings: $inSettings');
  await _shot('rewards-from-settings');

  // Sling and Stone.
  _navigator()?.popUntil((Route<Object?> r) => r.isFirst);
  unawaited(_navigator()?.pushNamed(AppRoutes.modes));
  await _pause(3);
  final bool sling = await _tapText('Sling and Stone');
  debugPrint('SPIKE play: sling tapped: $sling');
  await _shot('sling-load', settle: 3);
  await _pause(15);
  await _shot('sling-ready', settle: 0);
  await _tap(Offset(s.width * 0.5, s.height * 0.4));
  await _pause(3);
  for (int i = 0; i < 1; i++) {
    await _drag(Offset(s.width * 0.5, s.height * 0.78), Offset(s.width * (0.4 + 0.07 * i), s.height * 0.55));
    await _pause(4);
    await _shot('sling-$i', settle: 0);
  }
  // Back in for a second round: the pitch must not load again.
  _navigator()?.popUntil((Route<Object?> r) => r.isFirst);
  unawaited(_navigator()?.pushNamed(AppRoutes.modes));
  await _pause(3);
  final bool slingAgain = await _tapText('Sling and Stone');
  debugPrint('SPIKE sling again: tapped $slingAgain');
  await _pause(12);
  await _shot('sling-again', settle: 0);
  debugPrint('SPIKE flow: done');
}
