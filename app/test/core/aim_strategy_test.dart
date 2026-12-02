import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/core/input/aim_strategy.dart';
import 'package:tehillah/core/models/shot_params.dart';

void main() {
  test('starts aimed at the middle of the goal, straight', () {
    final AimStrategy s = AimStrategy();
    expect(s.aimX, 0);
    expect(s.aimY, closeTo(0.42, 1e-9));
    expect(s.curveStep, 0);
    expect(s.isCharging, isFalse);
  });

  test('nudging moves the crosshair and stays inside the goal', () {
    final AimStrategy s = AimStrategy();
    s.nudge(0.3, 0.2);
    expect(s.aimX, closeTo(0.3, 1e-9));
    expect(s.aimY, closeTo(0.62, 1e-9));
    s.nudge(5, 5);
    expect(s.aimX, 1);
    expect(s.aimY, 1);
    s.nudge(-9, -9);
    expect(s.aimX, -1);
    expect(s.aimY, 0);
  });

  test('charge rises with the hold and stops at full', () {
    final AimStrategy s = AimStrategy();
    expect(s.chargeAt(500), 0);
    s.begin(1000);
    expect(s.chargeAt(1000), 0);
    expect(s.chargeAt(1650), closeTo(0.5, 1e-9));
    expect(s.chargeAt(9000), 1);
  });

  test('a tap that is too short kicks nothing', () async {
    final AimStrategy s = AimStrategy();
    final List<ShotParams> seen = <ShotParams>[];
    s.shots.listen(seen.add);
    s.begin(0);
    expect(s.release(60), isNull);
    expect(seen, isEmpty);
    expect(s.isCharging, isFalse);
  });

  test('releasing after a hold sends the shot, with the power from the hold', () {
    final AimStrategy s = AimStrategy();
    final List<ShotParams> seen = <ShotParams>[];
    s.shots.listen(seen.add);
    s.nudge(0.4, 0.1);
    s.begin(0);
    final ShotParams? shot = s.release(1040);
    expect(shot, isNotNull);
    expect(seen.length, 1);
    expect(shot!.power, closeTo(0.8, 1e-9));
    expect(shot.direction, closeTo(0.4, 1e-9));
    expect(shot.elevation, closeTo(0.52, 1e-9));
    expect(shot.curve, 0);
  });

  test('a curl is aimed off so the ball ends on the crosshair', () {
    final AimStrategy s = AimStrategy();
    s.nudge(0.5, 0);
    s.setCurve(1);
    expect(s.curve, closeTo(0.7, 1e-9));
    final ShotParams p = s.paramsFor(0.8);
    expect(p.direction, closeTo(0.5 - 0.7 * 0.30, 1e-9));
    expect(p.curve, closeTo(0.7, 1e-9));
    s.setCurve(-1);
    expect(s.curveStep, -1);
    s.setCurve(-1);
    expect(s.curveStep, 0);
  });

  test('the direction never leaves the goal range', () {
    final AimStrategy s = AimStrategy();
    s.nudge(1, 0);
    s.setCurve(-1);
    final ShotParams p = s.paramsFor(0.7);
    expect(p.direction, lessThanOrEqualTo(1));
    s.nudge(-2, 0);
    s.setCurve(-1);
    s.setCurve(1);
    expect(s.paramsFor(0.7).direction, greaterThanOrEqualTo(-1));
  });

  test('the clean band is around the sweet power', () {
    final AimStrategy s = AimStrategy();
    expect(s.isSweet(0.78), isTrue);
    expect(s.isSweet(0.62), isTrue);
    expect(s.isSweet(0.97), isFalse);
    expect(s.isSweet(0.3), isFalse);
  });

  test('cancel drops a press without a shot', () {
    final AimStrategy s = AimStrategy();
    s.begin(0);
    s.cancel();
    expect(s.isCharging, isFalse);
    expect(s.release(900), isNull);
  });
}
