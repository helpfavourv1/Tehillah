import 'dart:math' as math;

import 'package:tehillah/game/art/vec3.dart';

/// Proportions of the figures, in metres. One place so every pose agrees.
abstract final class Body {
  static const double thigh = 0.45;
  static const double shin = 0.45;
  static const double upperArm = 0.30;
  static const double foreArm = 0.28;
  static const double ankle = 0.08;
  static const double hipHalf = 0.095;
  static const double shoulderHalf = 0.205;
  static const double standingHip = ankle + thigh + shin;
  static const double trunk = 0.56;
  static const double neck = 0.20;
  static const double headRadius = 0.108;
}

/// Where every joint is for one moment. Built from targets for the feet and
/// hands with [BodyPose.solve], so a pose is a handful of numbers and the legs
/// and arms bend where a leg or arm would.
final class BodyPose {
  const BodyPose({
    required this.pelvis,
    required this.chest,
    required this.head,
    required this.hipL,
    required this.hipR,
    required this.kneeL,
    required this.kneeR,
    required this.ankleL,
    required this.ankleR,
    required this.shoulderL,
    required this.shoulderR,
    required this.elbowL,
    required this.elbowR,
    required this.handL,
    required this.handR,
  });

  /// Builds a pose from the pelvis, the base of the neck, the head and the four
  /// end points. Legs bend their knees forward; arms bend their elbows back
  /// and a little outward.
  factory BodyPose.solve({
    required V3 pelvis,
    required V3 chest,
    required V3 head,
    required V3 footL,
    required V3 footR,
    required V3 handL,
    required V3 handR,
    V3 kneePoleL = const V3(0, 0, 1),
    V3 kneePoleR = const V3(0, 0, 1),
  }) {
    final V3 hipL = pelvis + const V3(-Body.hipHalf, 0, 0);
    final V3 hipR = pelvis + const V3(Body.hipHalf, 0, 0);
    final V3 shoulderL = chest + const V3(-Body.shoulderHalf, -0.05, 0);
    final V3 shoulderR = chest + const V3(Body.shoulderHalf, -0.05, 0);
    final Limb legL = solveLimb(hipL, footL, Body.thigh, Body.shin, kneePoleL);
    final Limb legR = solveLimb(hipR, footR, Body.thigh, Body.shin, kneePoleR);
    final Limb armL = solveLimb(shoulderL, handL, Body.upperArm, Body.foreArm, const V3(-0.5, -0.3, -1));
    final Limb armR = solveLimb(shoulderR, handR, Body.upperArm, Body.foreArm, const V3(0.5, -0.3, -1));
    return BodyPose(
      pelvis: pelvis,
      chest: chest,
      head: head,
      hipL: hipL,
      hipR: hipR,
      kneeL: legL.mid,
      kneeR: legR.mid,
      ankleL: legL.end,
      ankleR: legR.end,
      shoulderL: shoulderL,
      shoulderR: shoulderR,
      elbowL: armL.mid,
      elbowR: armR.mid,
      handL: armL.end,
      handR: armR.end,
    );
  }

  final V3 pelvis;
  final V3 chest;
  final V3 head;
  final V3 hipL;
  final V3 hipR;
  final V3 kneeL;
  final V3 kneeR;
  final V3 ankleL;
  final V3 ankleR;
  final V3 shoulderL;
  final V3 shoulderR;
  final V3 elbowL;
  final V3 elbowR;
  final V3 handL;
  final V3 handR;

  List<V3> get _all => <V3>[
        pelvis, chest, head, hipL, hipR, kneeL, kneeR, ankleL, ankleR,
        shoulderL, shoulderR, elbowL, elbowR, handL, handR, //
      ];

  static BodyPose _from(List<V3> j) => BodyPose(
        pelvis: j[0],
        chest: j[1],
        head: j[2],
        hipL: j[3],
        hipR: j[4],
        kneeL: j[5],
        kneeR: j[6],
        ankleL: j[7],
        ankleR: j[8],
        shoulderL: j[9],
        shoulderR: j[10],
        elbowL: j[11],
        elbowR: j[12],
        handL: j[13],
        handR: j[14],
      );

  /// Every joint moved between [a] and [b].
  static BodyPose lerp(BodyPose a, BodyPose b, double t) {
    final List<V3> ja = a._all;
    final List<V3> jb = b._all;
    return _from(<V3>[for (int i = 0; i < ja.length; i++) V3.lerp(ja[i], jb[i], t)]);
  }

  /// The whole body turned about the z axis through the pelvis, then moved by
  /// [by].
  BodyPose rolledAndMoved(double angle, V3 by) {
    return _from(<V3>[for (final V3 j in _all) j.rolled(angle, pelvis) + by]);
  }

  /// The lowest point of either ankle, for placing a shadow.
  double get lowestAnkle => math.min(ankleL.y, ankleR.y);
}
