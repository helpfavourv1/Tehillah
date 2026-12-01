import 'dart:math' as math;

import 'package:tehillah/game/art/body_pose.dart';
import 'package:tehillah/game/art/vec3.dart';

/// How a figure reacts once the ball has reached the goal.
enum Mood { none, celebrate, dejected }

/// Every pose the figures take, each a pure function of time so a kick can be
/// drawn at any moment and tested without a screen.
abstract final class Poses {
  static double _smooth(double t) {
    final double u = t.clamp(0, 1).toDouble();
    return u * u * (3 - 2 * u);
  }

  static const double _hipY = Body.standingHip - 0.015;

  static BodyPose _standing({
    required double pelvisY,
    double feetHalf = 0.13,
    double lean = 0,
    V3 handOffsetL = const V3(-0.04, -0.57, 0.04),
    V3 handOffsetR = const V3(0.04, -0.57, 0.04),
    double headDrop = 0,
  }) {
    final V3 pelvis = V3(0, pelvisY, 0);
    final V3 chest = pelvis + V3(0, Body.trunk, lean);
    final V3 head = chest + V3(0, Body.neck - headDrop, lean * 0.4 + 0.01);
    final V3 shoulderL = chest + const V3(-Body.shoulderHalf, -0.05, 0);
    final V3 shoulderR = chest + const V3(Body.shoulderHalf, -0.05, 0);
    return BodyPose.solve(
      pelvis: pelvis,
      chest: chest,
      head: head,
      footL: V3(-feetHalf, Body.ankle, 0),
      footR: V3(feetHalf, Body.ankle, 0),
      handL: shoulderL + handOffsetL,
      handR: shoulderR + handOffsetR,
    );
  }

  /// Standing, breathing a little. [clock] is seconds, only to move.
  static BodyPose idle(double clock) {
    final double breathe = 0.004 * math.sin(clock * 2.1);
    return _standing(pelvisY: _hipY + breathe);
  }

  /// A figure standing and watching, arms folded low, for the officials.
  static BodyPose watching(double clock, {double armsOut = 0}) {
    return _standing(
      pelvisY: _hipY + 0.003 * math.sin(clock * 1.7),
      handOffsetL: V3(-0.04 - 0.35 * armsOut, -0.40 + 0.3 * armsOut, 0.18),
      handOffsetR: V3(0.04 + 0.35 * armsOut, -0.40 + 0.3 * armsOut, 0.18),
    );
  }

  /// The player taking the kick.
  ///
  /// [run] is the run-up from 0 to 1, [swing] the kicking leg from 0 (drawn
  /// back) to 1 (followed through), [mood] and [moodTime] what happens after
  /// the ball arrives, and [clock] the time in seconds for small motion.
  static BodyPose shooter({
    required double run,
    required double swing,
    required Mood mood,
    required double moodTime,
    required double clock,
    double settle = 0,
  }) {
    if (run <= 0 && swing <= 0 && mood == Mood.none) {
      return idle(clock);
    }
    final double r = run.clamp(0, 1).toDouble();
    final double phase = r * math.pi * 4;
    final double back = _smooth((r - 0.72) / 0.28);
    final double s = swing.clamp(0, 1).toDouble();

    double legZ(double p) => 0.36 * math.sin(p);
    double legLift(double p) => 0.2 * math.max(0, math.cos(p));

    final double runBlend = r >= 1 ? 0 : 1 - back;
    final double bob = 0.024 * math.cos(phase * 2) * runBlend;

    // Feet.
    final V3 runL = V3(-0.12, Body.ankle + legLift(phase), legZ(phase));
    final V3 runR = V3(0.12, Body.ankle + legLift(phase + math.pi), legZ(phase + math.pi));
    final V3 plantL = V3.lerp(runL, const V3(-0.17, Body.ankle, 0.14), back);
    final V3 kickBack = V3.lerp(runR, const V3(0.14, 0.40, -0.52), back);
    final double easeS = _smooth(s);
    final V3 kickFree = V3(
      0.14 + 0.03 * s,
      0.10 + 0.40 * math.pow(s, 2.2) + 0.28 * (1 - s) * (1 - s),
      -0.52 + 1.5 * easeS,
    );
    final V3 footR = s > 0 ? kickFree : kickBack;
    final V3 footL = plantL;

    final double forward = 0.28 * s;
    final double pelvisY = _hipY - 0.045 * back + bob - 0.01 * s;
    final V3 pelvis = V3(0, pelvisY, forward);
    final double lean = 0.07 * runBlend - 0.05 * back + 0.13 * s;
    final V3 chest = pelvis + V3(0, Body.trunk - 0.02 * s, lean);
    final V3 head = chest + V3(0, Body.neck, 0.01 + lean * 0.3);

    final V3 shoulderL = chest + const V3(-Body.shoulderHalf, -0.05, 0);
    final V3 shoulderR = chest + const V3(Body.shoulderHalf, -0.05, 0);
    // Arms swing against the legs; at the strike the left arm goes out wide.
    V3 handL = shoulderL + V3(-0.04, -0.46, -0.30 * math.sin(phase) * runBlend);
    V3 handR = shoulderR + V3(0.04, -0.46, -0.30 * math.sin(phase + math.pi) * runBlend);
    handL = V3.lerp(handL, shoulderL + const V3(-0.55, 0.12, 0.08), back);
    handR = V3.lerp(handR, shoulderR + const V3(0.30, -0.15, -0.30), back);
    if (s > 0) {
      handL = V3.lerp(handL, shoulderL + const V3(-0.52, 0.02, -0.08), s);
      handR = V3.lerp(handR, shoulderR + const V3(0.28, 0.0, 0.34), s);
    }

    BodyPose base = BodyPose.solve(
      pelvis: pelvis,
      chest: chest,
      head: head,
      footL: footL,
      footR: footR,
      handL: handL,
      handR: handR,
    );

    if (settle > 0 && mood == Mood.none) {
      // After the follow-through the player straightens up and watches the ball.
      final BodyPose watch = _standing(
        pelvisY: _hipY + 0.002 * math.sin(clock * 1.9),
        lean: 0.05,
        feetHalf: 0.15,
        handOffsetL: const V3(-0.06, -0.50, 0.08),
        handOffsetR: const V3(0.06, -0.50, 0.08),
      );
      base = BodyPose.lerp(base, watch, _smooth(settle));
    }
    if (mood == Mood.celebrate) {
      final double t = moodTime;
      final double jump = 0.14 * math.sin(math.pi * math.min(t * 1.6, 1.0));
      final double hop = t > 0.62 ? 0.10 * math.sin(math.pi * math.min((t - 0.62) * 1.7, 1.0)) : 0;
      final double up = jump + hop;
      final V3 p = V3(0, _hipY + up, 0.12);
      final V3 c = p + const V3(0, Body.trunk, 0.0);
      final V3 sL = c + const V3(-Body.shoulderHalf, -0.05, 0);
      final V3 sR = c + const V3(Body.shoulderHalf, -0.05, 0);
      final BodyPose joy = BodyPose.solve(
        pelvis: p,
        chest: c,
        head: c + const V3(0, Body.neck, 0.0),
        footL: V3(-0.16, Body.ankle + math.max(up - 0.02, 0) * 0.8, 0.05),
        footR: V3(0.16, Body.ankle + math.max(up - 0.02, 0) * 0.8, -0.02),
        handL: sL + V3(-0.28, 0.60 + 0.04 * math.sin(t * 11), 0.0),
        handR: sR + V3(0.28, 0.60 + 0.04 * math.sin(t * 11 + 1), 0.0),
      );
      return BodyPose.lerp(base, joy, _smooth(t / 0.25));
    }
    if (mood == Mood.dejected) {
      final double t = moodTime;
      final V3 p = V3(0, _hipY - 0.03, 0.12);
      final V3 c = p + V3(0, Body.trunk - 0.03, 0.10);
      final V3 h = c + const V3(0, Body.neck - 0.04, 0.05);
      final BodyPose sad = BodyPose.solve(
        pelvis: p,
        chest: c,
        head: h,
        footL: const V3(-0.15, Body.ankle, 0.04),
        footR: const V3(0.15, Body.ankle, 0.0),
        handL: h + const V3(-0.10, 0.0, -0.10),
        handR: h + const V3(0.10, 0.0, -0.10),
      );
      return BodyPose.lerp(base, sad, _smooth(t / 0.45));
    }
    return base;
  }

  /// The goalkeeper. [x] and [y] are where the body's centre is, [tilt] how far
  /// it has turned over towards +x, [stretch] 0 for the ready stance and 1 for
  /// a full dive.
  static BodyPose keeper({
    required double x,
    required double y,
    required double tilt,
    required double stretch,
    required double clock,
    required Mood mood,
    required double moodTime,
  }) {
    final double e = stretch.clamp(0, 1).toDouble();
    const double crouch = 0.10;
    final double pelvisWorldY = y - crouch * (1 - e);
    final double sway = e == 0 ? 0.05 * math.sin(clock * 2.6) : 0;

    // Ready stance, pelvis at the origin.
    const double leanReady = 0.10;
    final V3 chestR = const V3(0, Body.trunk - 0.04, leanReady);
    final BodyPose ready = BodyPose.solve(
      pelvis: V3.zero,
      chest: chestR,
      head: chestR + const V3(0, Body.neck - 0.02, 0.04),
      footL: V3(-0.27, Body.ankle - pelvisWorldY, 0.02),
      footR: V3(0.27, Body.ankle - pelvisWorldY, 0.02),
      handL: chestR + const V3(-0.50, -0.26, 0.26),
      handR: chestR + const V3(0.50, -0.26, 0.26),
    );
    // Full stretch: arms overhead, legs trailing.
    const V3 chestD = V3(0, Body.trunk - 0.02, 0.04);
    final BodyPose dive = BodyPose.solve(
      pelvis: V3.zero,
      chest: chestD,
      head: chestD + const V3(0, Body.neck, 0.05),
      footL: const V3(-0.10, -0.86, -0.14),
      footR: const V3(0.10, -0.84, -0.06),
      handL: chestD + const V3(-0.11, 0.56, 0.12),
      handR: chestD + const V3(0.11, 0.56, 0.12),
      kneePoleL: const V3(0, 0, -1),
      kneePoleR: const V3(0, 0, -1),
    );
    BodyPose body = BodyPose.lerp(ready, dive, _smooth(e));

    if (mood == Mood.celebrate && e < 0.2) {
      final double t = moodTime;
      final V3 c = const V3(0, Body.trunk, 0.0);
      final BodyPose joy = BodyPose.solve(
        pelvis: V3.zero,
        chest: c,
        head: c + const V3(0, Body.neck, 0),
        footL: V3(-0.18, Body.ankle - pelvisWorldY + 0.04, 0.0),
        footR: V3(0.18, Body.ankle - pelvisWorldY + 0.04, 0.0),
        handL: c + V3(-0.32, 0.55 + 0.05 * math.sin(t * 10), 0.05),
        handR: c + V3(0.32, 0.55 + 0.05 * math.sin(t * 10 + 1), 0.05),
      );
      body = BodyPose.lerp(body, joy, _smooth(t / 0.25));
    }
    return body.rolledAndMoved(tilt, V3(x + sway, pelvisWorldY, 0));
  }
}
