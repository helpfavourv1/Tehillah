import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart';
import 'package:tehillah/game/art/body_pose.dart';
import 'package:tehillah/game/art/player_look.dart';
import 'package:tehillah/game/art/vec3.dart';

/// Which way the figure faces relative to the camera.
enum Facing {
  /// The camera sees the figure's back (the shooter).
  away,

  /// The camera sees the figure's front (the keeper, the officials).
  toward,
}

/// Draws a [BodyPose] as a shaded, solid-looking figure: tapered limbs with a lit
/// side and a shaded side, a kit with trim and a number, boots, gloves, a head
/// with hair. Only flat colours and a few translucent overlays are used, no
/// shaders, so it stays cheap on a slow phone.
abstract final class PlayerPainter {
  /// How much a metre of depth lifts a point on screen, for the slightly raised
  /// camera.
  static const double _depthLift = 0.26;

  static void paint(
    Canvas canvas,
    BodyPose pose,
    PlayerLook look, {
    required Offset origin,
    required double scale,
    required Facing facing,
  }) {
    final _Draw d = _Draw(canvas, origin, scale, facing == Facing.away ? 1 : -1);
    final bool detail = scale >= 28;

    final bool away = facing == Facing.away;
    // The leg that is farther from the camera is drawn first.
    final bool leftFarther = away ? pose.ankleL.z >= pose.ankleR.z : pose.ankleL.z <= pose.ankleR.z;
    if (leftFarther) {
      _leg(d, pose.hipL, pose.kneeL, pose.ankleL, look, left: true);
      _leg(d, pose.hipR, pose.kneeR, pose.ankleR, look, left: false);
    } else {
      _leg(d, pose.hipR, pose.kneeR, pose.ankleR, look, left: false);
      _leg(d, pose.hipL, pose.kneeL, pose.ankleL, look, left: true);
    }

    // An arm that reaches away from the camera is hidden by the body.
    bool behind(V3 hand, V3 shoulder) =>
        (away ? hand.z - shoulder.z : shoulder.z - hand.z) > 0.16;
    final bool armLBehind = behind(pose.handL, pose.shoulderL);
    final bool armRBehind = behind(pose.handR, pose.shoulderR);
    if (armLBehind) {
      _arm(d, pose.shoulderL, pose.elbowL, pose.handL, look);
    }
    if (armRBehind) {
      _arm(d, pose.shoulderR, pose.elbowR, pose.handR, look);
    }

    _shorts(d, pose, look);
    _torso(d, pose, look, away: away, detail: detail);

    if (!armLBehind) {
      _arm(d, pose.shoulderL, pose.elbowL, pose.handL, look);
    }
    if (!armRBehind) {
      _arm(d, pose.shoulderR, pose.elbowR, pose.handR, look);
    }

    _neckAndHead(d, pose, look, away: away, detail: detail);
  }

  // ---- parts ---------------------------------------------------------------

  static void _leg(_Draw d, V3 hip, V3 knee, V3 ankle, PlayerLook look, {required bool left}) {
    final V3 midThigh = V3.lerp(hip, knee, 0.42);
    // Skin of the thigh from the shorts down to the knee.
    d.limb(midThigh, knee, 0.082, 0.066, look.skin);
    // Sock from the knee to the boot.
    d.limb(knee, ankle, 0.062, 0.046, look.socks);
    d.band(V3.lerp(knee, ankle, 0.08), 0.064, look.trim, 0.014);
    // Boot.
    final Offset a = d.pt(ankle);
    final double s = d.scale;
    final Offset toe = d.pt(ankle + const V3(0, -0.045, 0.10));
    final Paint boot = Paint()..color = look.boots;
    final Path foot = Path()
      ..moveTo(a.dx - 0.05 * s, a.dy - 0.01 * s)
      ..lineTo(a.dx + 0.05 * s, a.dy - 0.01 * s)
      ..lineTo(toe.dx + 0.06 * s, toe.dy + 0.05 * s)
      ..lineTo(toe.dx - 0.06 * s, toe.dy + 0.05 * s)
      ..close();
    d.canvas.drawPath(foot, boot);
    d.canvas.drawOval(
      Rect.fromCenter(center: Offset((a.dx + toe.dx) / 2, (a.dy + toe.dy) / 2 + 0.045 * s), width: 0.13 * s, height: 0.075 * s),
      boot,
    );
    d.canvas.drawOval(
      Rect.fromCenter(center: Offset(a.dx - (left ? 0.01 : -0.01) * s, a.dy + 0.025 * s), width: 0.05 * s, height: 0.018 * s),
      Paint()..color = const Color(0x33FFFFFF),
    );
  }

  static void _shorts(_Draw d, BodyPose p, PlayerLook look) {
    d.limb(p.hipL, V3.lerp(p.hipL, p.kneeL, 0.46), 0.108, 0.095, look.shorts);
    d.limb(p.hipR, V3.lerp(p.hipR, p.kneeR, 0.46), 0.108, 0.095, look.shorts);
    final Path seat = Path();
    final List<Offset> pts = <Offset>[
      d.pt(p.hipL + const V3(-0.105, 0.10, 0)),
      d.pt(p.hipR + const V3(0.105, 0.10, 0)),
      d.pt(p.hipR + const V3(0.10, -0.10, 0)),
      d.pt(p.hipL + const V3(-0.10, -0.10, 0)),
    ];
    seat.addPolygon(pts, true);
    d.canvas.drawPath(seat, Paint()..color = look.shorts);
    // A shaded right side and a lit left side.
    d.canvas.drawPath(
      Path()..addPolygon(<Offset>[
        Offset.lerp(pts[0], pts[1], 0.6)!,
        pts[1],
        pts[2],
        Offset.lerp(pts[3], pts[2], 0.6)!,
      ], true),
      Paint()..color = const Color(0x24000000),
    );
    // Waistband.
    d.canvas.drawLine(
      pts[0],
      pts[1],
      Paint()
        ..color = look.trim.withValues(alpha: 0.85)
        ..strokeWidth = 0.022 * d.scale
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _torso(_Draw d, BodyPose p, PlayerLook look, {required bool away, required bool detail}) {
    final Offset sL = d.pt(p.shoulderL + const V3(-0.035, 0.055, 0));
    final Offset sR = d.pt(p.shoulderR + const V3(0.035, 0.055, 0));
    final Offset neck = d.pt(p.chest + const V3(0, 0.045, 0));
    final Offset wL = d.pt(p.hipL + const V3(-0.04, 0.12, 0));
    final Offset wR = d.pt(p.hipR + const V3(0.04, 0.12, 0));
    final Offset hL = d.pt(p.hipL + const V3(-0.055, -0.04, 0));
    final Offset hR = d.pt(p.hipR + const V3(0.055, -0.04, 0));
    final Path shirt = Path()
      ..moveTo(sL.dx, sL.dy)
      ..quadraticBezierTo(neck.dx, neck.dy + 0.03 * d.scale, sR.dx, sR.dy)
      ..quadraticBezierTo(
        (sR.dx + wR.dx) / 2 + 0.03 * d.scale,
        (sR.dy + wR.dy) / 2,
        wR.dx,
        wR.dy,
      )
      ..lineTo(hR.dx, hR.dy)
      ..lineTo(hL.dx, hL.dy)
      ..lineTo(wL.dx, wL.dy)
      ..quadraticBezierTo(
        (sL.dx + wL.dx) / 2 - 0.03 * d.scale,
        (sL.dy + wL.dy) / 2,
        sL.dx,
        sL.dy,
      )
      ..close();
    d.canvas.drawPath(shirt, Paint()..color = look.shirt);
    d.canvas.drawPath(
      shirt,
      Paint()
        ..color = look.shirt
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.03 * d.scale
        ..strokeJoin = StrokeJoin.round,
    );
    // Lit left, shaded right.
    d.canvas.save();
    d.canvas.clipPath(shirt);
    d.canvas.drawPath(
      Path()..addPolygon(<Offset>[
        Offset.lerp(sL, sR, 0.58)!,
        sR + Offset(0.05 * d.scale, 0),
        wR + Offset(0.05 * d.scale, 0.06 * d.scale),
        Offset.lerp(wL, wR, 0.58)!,
      ], true),
      Paint()..color = const Color(0x2E000000),
    );
    d.canvas.drawPath(
      Path()..addPolygon(<Offset>[
        sL - Offset(0.05 * d.scale, 0),
        Offset.lerp(sL, sR, 0.24)!,
        Offset.lerp(wL, wR, 0.24)!,
        wL - Offset(0.05 * d.scale, 0),
      ], true),
      Paint()..color = const Color(0x1AFFFFFF),
    );
    // Hem trim.
    d.canvas.drawLine(
      Offset.lerp(hL, wL, 0.12)!,
      Offset.lerp(hR, wR, 0.12)!,
      Paint()
        ..color = look.trim.withValues(alpha: 0.9)
        ..strokeWidth = 0.025 * d.scale,
    );
    d.canvas.restore();
    // Collar.
    final Paint collar = Paint()
      ..color = look.trim
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, 0.026 * d.scale)
      ..strokeCap = StrokeCap.round;
    d.canvas.drawPath(
      Path()
        ..moveTo(neck.dx - 0.07 * d.scale, neck.dy - 0.005 * d.scale)
        ..quadraticBezierTo(neck.dx, neck.dy + (away ? 0.04 : 0.075) * d.scale, neck.dx + 0.07 * d.scale, neck.dy - 0.005 * d.scale),
      collar,
    );
    if (away && look.number != null && detail) {
      _number(d, look.number!, look.trim, Offset.lerp(Offset.lerp(sL, sR, 0.5)!, Offset.lerp(wL, wR, 0.5)!, 0.46)!);
    }
  }

  static final Map<int, TextPainter> _numbers = <int, TextPainter>{};

  static void _number(_Draw d, int number, Color color, Offset centre) {
    final int px = math.max(8, (0.23 * d.scale / 2).round() * 2);
    final int key = (number * 1000 + px) * 31 + color.toARGB32() % 31;
    TextPainter? tp = _numbers[key];
    if (tp == null) {
      if (_numbers.length > 96) {
        _numbers.clear();
      }
      tp = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w800,
            fontSize: px.toDouble(),
            color: color.withValues(alpha: 0.95),
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      _numbers[key] = tp;
    }
    tp.paint(d.canvas, centre - Offset(tp.width / 2, tp.height / 2));
  }

  static void _arm(_Draw d, V3 shoulder, V3 elbow, V3 hand, PlayerLook look) {
    final Color sleeve = look.shirt;
    final Color skin = look.skin;
    if (look.longSleeves) {
      d.limb(shoulder, elbow, 0.062, 0.055, sleeve);
      d.limb(elbow, hand, 0.052, 0.045, sleeve);
    } else {
      final V3 cuff = V3.lerp(shoulder, elbow, 0.62);
      d.limb(cuff, elbow, 0.052, 0.046, skin);
      d.limb(elbow, hand, 0.046, 0.038, skin);
      d.limb(shoulder, cuff, 0.066, 0.06, sleeve);
      d.band(cuff, 0.06, look.trim, 0.014);
    }
    final Color? glove = look.glove;
    final Offset h = d.pt(hand);
    if (glove != null) {
      d.canvas.drawCircle(h, 0.072 * d.scale, Paint()..color = glove);
      d.canvas.drawCircle(h + Offset(0.02 * d.scale, 0.02 * d.scale), 0.05 * d.scale, Paint()..color = const Color(0x22000000));
      d.canvas.drawLine(
        h - Offset(0.03 * d.scale, 0),
        h + Offset(0.03 * d.scale, 0),
        Paint()
          ..color = const Color(0x44000000)
          ..strokeWidth = math.max(1, 0.01 * d.scale),
      );
    } else {
      d.canvas.drawCircle(h, 0.04 * d.scale, Paint()..color = skin);
    }
  }

  static void _neckAndHead(_Draw d, BodyPose p, PlayerLook look, {required bool away, required bool detail}) {
    final Color skin = look.skin;
    final Color skinShade = _darker(skin, 0.16);
    d.limb(p.chest + const V3(0, 0.02, 0), p.head + const V3(0, -0.07, 0), 0.052, 0.05, skinShade);
    final Offset h = d.pt(p.head);
    final double s = d.scale;
    final double r = Body.headRadius * s;
    // Ears.
    d.canvas.drawCircle(h + Offset(-r * 0.98, r * 0.12), r * 0.26, Paint()..color = skinShade);
    d.canvas.drawCircle(h + Offset(r * 0.98, r * 0.12), r * 0.26, Paint()..color = skinShade);
    // Head.
    d.canvas.drawOval(Rect.fromCenter(center: h, width: r * 2, height: r * 2.2), Paint()..color = skin);
    d.canvas.drawOval(
      Rect.fromCenter(center: h + Offset(r * 0.32, r * 0.1), width: r * 1.2, height: r * 1.9),
      Paint()..color = const Color(0x16000000),
    );
    final Paint hair = Paint()..color = look.hair;
    d.canvas.save();
    d.canvas.clipRect(Rect.fromLTRB(h.dx - r * 1.6, h.dy - r * 2.2, h.dx + r * 1.6, h.dy + (away ? r * 0.5 : -r * 0.2)));
    final double size = look.hairStyle == 2 ? 1.2 : (look.hairStyle == 1 ? 1.02 : 1.1);
    d.canvas.drawOval(
      Rect.fromCenter(center: h + Offset(0, -r * 0.05), width: r * 2 * size, height: r * 2.25 * size),
      hair,
    );
    d.canvas.restore();
    if (!away) {
      // Fringe line and the face.
      d.canvas.drawPath(
        Path()
          ..moveTo(h.dx - r * 0.95, h.dy - r * 0.2)
          ..quadraticBezierTo(h.dx, h.dy - r * 0.72, h.dx + r * 0.95, h.dy - r * 0.2)
          ..lineTo(h.dx + r, h.dy - r * 0.55)
          ..lineTo(h.dx - r, h.dy - r * 0.55)
          ..close(),
        hair,
      );
      if (detail) {
        final Paint eye = Paint()..color = const Color(0xFF1B1411);
        d.canvas.drawOval(Rect.fromCenter(center: h + Offset(-r * 0.36, r * 0.14), width: r * 0.2, height: r * 0.14), eye);
        d.canvas.drawOval(Rect.fromCenter(center: h + Offset(r * 0.36, r * 0.14), width: r * 0.2, height: r * 0.14), eye);
        d.canvas.drawLine(
          h + Offset(-r * 0.2, r * 0.58),
          h + Offset(r * 0.2, r * 0.58),
          Paint()
            ..color = skinShade
            ..strokeWidth = math.max(1, r * 0.08)
            ..strokeCap = StrokeCap.round,
        );
      }
    } else if (look.hairStyle != 1) {
      d.canvas.drawOval(
        Rect.fromCenter(center: h + Offset(r * 0.35, -r * 0.35), width: r * 0.8, height: r * 0.5),
        Paint()..color = const Color(0x18FFFFFF),
      );
    }
  }

  static Color _darker(Color c, double amount) =>
      Color.lerp(c, const Color(0xFF000000), amount)!;
}

/// The mapping from a figure's metres to canvas pixels, and the shaded limb
/// primitive.
final class _Draw {
  _Draw(this.canvas, this.origin, this.scale, this._depthSign);

  final Canvas canvas;
  final Offset origin;
  final double scale;
  final double _depthSign;

  Offset pt(V3 v) => Offset(
        origin.dx + v.x * scale,
        origin.dy - (v.y + PlayerPainter._depthLift * _depthSign * v.z) * scale,
      );

  /// A tapered limb from [a] (radius [ra]) to [b] (radius [rb]) with a lit edge
  /// and a shaded edge.
  void limb(V3 a, V3 b, double ra, double rb, Color color) {
    final Offset pa = pt(a);
    final Offset pb = pt(b);
    final double dx = pb.dx - pa.dx;
    final double dy = pb.dy - pa.dy;
    final double len = math.sqrt(dx * dx + dy * dy);
    final double r1 = math.max(ra * scale, 0.8);
    final double r2 = math.max(rb * scale, 0.8);
    final Paint fill = Paint()..color = color;
    canvas.drawCircle(pa, r1, fill);
    canvas.drawCircle(pb, r2, fill);
    if (len < 0.5) {
      return;
    }
    final Offset n = Offset(-dy / len, dx / len);
    canvas.drawPath(
      Path()..addPolygon(<Offset>[pa + n * r1, pb + n * r2, pb - n * r2, pa - n * r1], true),
      fill,
    );
    // Shade the side away from the light (right), light the other.
    final Offset right = n.dx >= 0 ? n : -n;
    final Paint shade = Paint()..color = const Color(0x26000000);
    canvas.drawPath(
      Path()..addPolygon(<Offset>[
        pa + right * r1 * 0.15,
        pb + right * r2 * 0.15,
        pb + right * r2,
        pa + right * r1,
      ], true),
      shade,
    );
    final Paint light = Paint()..color = const Color(0x1FFFFFFF);
    canvas.drawPath(
      Path()..addPolygon(<Offset>[
        pa - right * r1 * 0.85,
        pb - right * r2 * 0.85,
        pb - right * r2 * 0.4,
        pa - right * r1 * 0.4,
      ], true),
      light,
    );
  }

  /// A thin band across a limb at [at], [width] metres across.
  void band(V3 at, double radius, Color color, double thickness) {
    final Offset c = pt(at);
    canvas.drawLine(
      c - Offset(radius * scale, 0),
      c + Offset(radius * scale, 0),
      Paint()
        ..color = color
        ..strokeWidth = math.max(1, thickness * scale)
        ..strokeCap = StrokeCap.butt,
    );
  }
}
