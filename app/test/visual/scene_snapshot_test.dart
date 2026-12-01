import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/models/kick_record.dart';
import 'package:tehillah/core/models/match_side.dart';
import 'package:tehillah/core/models/shot_outcome.dart';
import 'package:tehillah/core/models/shot_params.dart';
import 'package:tehillah/game/components/ball.dart';
import 'package:tehillah/game/components/crowd_life.dart';
import 'package:tehillah/game/components/effects.dart';
import 'package:tehillah/game/components/goal.dart';
import 'package:tehillah/game/components/keeper.dart';
import 'package:tehillah/game/components/officials.dart';
import 'package:tehillah/game/components/pitch.dart';
import 'package:tehillah/game/components/scene_layer.dart';
import 'package:tehillah/game/components/shooter.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/theme/tokens.dart';

/// Not a test of behaviour: draws the match scene at set moments and saves the
/// pictures, so the art can be looked at. It does nothing unless TEHILLAH_SHOTS
/// names a folder, so normal runs skip it.
KickRecord kickOf(ShotResult r, {double dir = 0.55, double elev = 0.45}) => KickRecord(
      side: MatchSide.player,
      round: 1,
      params: ShotParams(direction: dir, elevation: elev, power: 0.8, curve: 0.5),
      outcome: ShotOutcome(r, KeeperDive.rightLow),
    );

List<SceneLayer> layers(MatchWorld w) {
  final List<SceneLayer> l = <SceneLayer>[
    Pitch(),
    CrowdLife(w),
    Officials(w, referee: false),
    GoalNet(w),
    Keeper(w),
    GoalFrame(),
    Officials(w, referee: true),
    Shooter(w),
    Ball(w),
    Effects(w),
  ];
  l.sort((SceneLayer a, SceneLayer b) => a.priority.compareTo(b.priority));
  return l;
}

Future<void> loadFonts() async {
  final FontLoader loader = FontLoader('Inter');
  for (final String f in <String>['Regular', 'Bold']) {
    final Uint8List bytes = File('assets/fonts/Inter-$f.ttf').readAsBytesSync();
    loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> save(String dir, String name, MatchWorld w, AppPalette pal, int width, int height) async {
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final ui.Canvas canvas = ui.Canvas(recorder);
  final PitchProjection p = PitchProjection.fit(width.toDouble(), height.toDouble());
  for (final SceneLayer l in layers(w)) {
    l.paintScene(canvas, p, pal);
  }
  final ui.Image image = await recorder.endRecording().toImage(width, height);
  final ByteData? data = await image.toByteData(format: ui.ImageByteFormat.png);
  File('$dir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
}

void advanceTo(MatchWorld w, double t) {
  double now = w.elapsed;
  while (now < t - 1e-9) {
    final double step = (t - now) > 0.05 ? 0.05 : (t - now);
    w.update(step);
    now = w.elapsed;
  }
}

void main() {
  final String? dir = Platform.environment['TEHILLAH_SHOTS'];
  testWidgets('save pictures of the scene', (WidgetTester tester) async {
    await tester.runAsync(() async {
      await loadFonts();
      Directory(dir!).createSync(recursive: true);
      const int w = 720;
      const int h = 1640;
      MatchWorld fresh() => MatchWorld()..appearanceSeed = 5..ballMarks = 3;

      await save(dir, '01_idle_light', fresh(), AppPalette.light, w, h);
      await save(dir, '02_idle_dark', fresh(), AppPalette.dark, w, h);

      MatchWorld run = fresh()..play(kickOf(ShotResult.goal));
      advanceTo(run, run.script!.timeline.runUp * 0.45);
      await save(dir, '03_runup', run, AppPalette.light, w, h);

      run = fresh()..play(kickOf(ShotResult.goal));
      advanceTo(run, run.script!.timeline.runUp * 0.95);
      await save(dir, '04_backswing', run, AppPalette.light, w, h);

      run = fresh()..play(kickOf(ShotResult.goal));
      advanceTo(run, run.script!.timeline.strikeAt + 0.14);
      await save(dir, '05_strike', run, AppPalette.light, w, h);

      run = fresh()..play(kickOf(ShotResult.goal));
      final double mid = run.script!.timeline.flightStart + run.script!.timeline.flightSeconds * 0.55;
      advanceTo(run, mid);
      await save(dir, '06_flight', run, AppPalette.light, w, h);

      run = fresh()..play(kickOf(ShotResult.goal));
      advanceTo(run, run.script!.timeline.contactAt + 0.45);
      await save(dir, '07_goal', run, AppPalette.light, w, h);

      run = fresh()..play(kickOf(ShotResult.goal));
      advanceTo(run, run.script!.timeline.contactAt + 0.45);
      await save(dir, '08_goal_dark', run, AppPalette.dark, w, h);

      run = fresh()..play(kickOf(ShotResult.saved));
      advanceTo(run, run.script!.timeline.contactAt + 0.7);
      await save(dir, '09_saved', run, AppPalette.light, w, h);

      run = fresh()..play(kickOf(ShotResult.wide, dir: 0.9));
      advanceTo(run, run.script!.timeline.contactAt + 0.9);
      await save(dir, '10_wide', run, AppPalette.light, w, h);

      final MatchWorld opp = fresh()..idleShooter = MatchSide.opponent;
      await save(dir, '11_opponent_idle', opp, AppPalette.light, w, h);
      await save(dir, '12_landscape', fresh(), AppPalette.light, 1600, 720);
      await save(dir, '13_small_phone', fresh(), AppPalette.light, 360, 780);
    });
  }, skip: dir == null);
}
