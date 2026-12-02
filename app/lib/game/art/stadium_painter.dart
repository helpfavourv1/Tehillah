import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' hide Gradient;
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:tehillah/theme/tokens.dart';

/// Where the stand and its crowd sit on screen, for the layers that animate it.
typedef StandBounds = ({double left, double top, double right, double bottom});

/// Paints everything behind the players that never moves: the sky, the stand
/// with its crowd, the advertising boards, the mown grass and the markings.
/// It is drawn once for a canvas size and palette into a [Picture], and the
/// match layer replays that picture every frame, so the cost of a full stadium
/// is paid once.
abstract final class StadiumPainter {
  // The stand behind the goal.
  static const double boardZ = -6.6;
  static const double boardHeight = 0.9;
  static const double standFrontZ = -8.2;
  static const double rowDepth = 0.85;
  static const double rowRise = 0.62;
  static const int rows = 15;

  static const double _nearZ = Tuning.cameraZ - Tuning.nearPlane - 0.01;

  static const List<String> _boardWords = <String>[
    'TEHILLAH',
    'PSALM 150',
    'SELAH',
    'HALLELUJAH',
    'PRAISE HIM',
    'PSALM 23',
  ];

  /// The place on screen the crowd occupies, so effects can sit inside it.
  static StandBounds standBounds(PitchProjection p) {
    final ScreenPoint top = p.projectClamped(0, standTopY, standFrontZ - rowDepth * rows);
    final ScreenPoint bottom = p.projectClamped(0, boardHeight, boardZ);
    return (left: 0, top: top.y, right: p.width, bottom: bottom.y);
  }

  static const double standTopY = 0.9 + rowRise * rows + 0.8;

  static Picture build(PitchProjection p, AppPalette c) {
    final PictureRecorder recorder = PictureRecorder();
    final Canvas canvas = Canvas(recorder, Rect.fromLTWH(0, 0, p.width, p.height));
    final bool night = c.mode == PaletteMode.dark;
    _sky(canvas, p, night);
    _stand(canvas, p, night);
    _boards(canvas, p, night);
    _grass(canvas, p, c, night);
    _markings(canvas, p, c);
    _vignette(canvas, p, night);
    return recorder.endRecording();
  }

  // ---- sky -----------------------------------------------------------------

  static void _sky(Canvas canvas, PitchProjection p, bool night) {
    final Rect rect = Rect.fromLTWH(0, 0, p.width, math.max(p.horizon + 40, 1));
    final List<Color> colors = night
        ? const <Color>[Color(0xFF050914), Color(0xFF101C38), Color(0xFF263B63)]
        : const <Color>[Color(0xFF4F9BE8), Color(0xFF8CC3F2), Color(0xFFD6ECFA)];
    canvas.drawRect(
      rect,
      Paint()
        ..shader = Gradient.linear(
          rect.topCenter,
          rect.bottomCenter,
          colors,
          const <double>[0, 0.62, 1],
        ),
    );
    final math.Random rng = math.Random(11);
    if (night) {
      final Paint star = Paint()..color = const Color(0x99FFFFFF);
      for (int i = 0; i < 46; i++) {
        canvas.drawCircle(
          Offset(rng.nextDouble() * p.width, rng.nextDouble() * p.horizon * 0.8),
          0.5 + rng.nextDouble() * 1.0,
          star,
        );
      }
    } else {
      final Paint cloud = Paint()..color = const Color(0x55FFFFFF);
      for (int i = 0; i < 5; i++) {
        final double cx = rng.nextDouble() * p.width;
        final double cy = p.horizon * (0.15 + rng.nextDouble() * 0.45);
        final double w = p.width * (0.18 + rng.nextDouble() * 0.2);
        canvas.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: w * 0.22), cloud);
        canvas.drawOval(Rect.fromCenter(center: Offset(cx + w * 0.22, cy - w * 0.05), width: w * 0.6, height: w * 0.2), cloud);
      }
    }
  }

  // ---- stand ---------------------------------------------------------------

  static double _rowZ(int r) => standFrontZ - rowDepth * r;
  static double _rowY(int r) => 0.9 + rowRise * r;

  static void _stand(Canvas canvas, PitchProjection p, bool night) {
    final Color concrete = night ? const Color(0xFF1B2233) : const Color(0xFF9DA7B6);
    final Color seatA = night ? const Color(0xFF252E45) : const Color(0xFFB6C0CE);
    final Color seatB = night ? const Color(0xFF1E2639) : const Color(0xFFA3AEBD);

    // The wall behind the boards.
    final ScreenPoint wallTop = p.projectClamped(0, _rowY(0), standFrontZ);
    final ScreenPoint boardTop = p.projectClamped(0, boardHeight, boardZ);
    canvas.drawRect(Rect.fromLTRB(0, wallTop.y, p.width, boardTop.y + 2), Paint()..color = concrete);

    // Rows from the farthest to the nearest, each a seat step with its crowd.
    final math.Random rng = math.Random(7);
    final List<Color> shirts = night
        ? const <Color>[
            Color(0xFFC94A4A), Color(0xFFE9E9EE), Color(0xFF3F7FD6), Color(0xFFE5B93B),
            Color(0xFF3FAF7C), Color(0xFF8E64C9), Color(0xFFD9772E), Color(0xFF2B2F3B),
          ]
        : const <Color>[
            Color(0xFFD94B4B), Color(0xFFF4F4F6), Color(0xFF3F7FD6), Color(0xFFF0C23E),
            Color(0xFF39B07C), Color(0xFF8E64C9), Color(0xFFE5822F), Color(0xFF31384A),
          ];
    const List<Color> skins = <Color>[
      Color(0xFFF1C9A5), Color(0xFFD9A47A), Color(0xFFB57B54), Color(0xFF8A5A3B), Color(0xFF5E3B26),
    ];
    for (int r = rows - 1; r >= 0; r--) {
      final double z = _rowZ(r);
      final double? s = p.scaleAt(z);
      if (s == null) {
        continue;
      }
      final ScreenPoint floor = p.projectClamped(0, _rowY(r), z);
      final ScreenPoint ceil = p.projectClamped(0, _rowY(r) + 0.6, z);
      canvas.drawRect(
        Rect.fromLTRB(0, ceil.y, p.width, floor.y + 1.5),
        Paint()..color = r.isEven ? seatA : seatB,
      );
      // Dim the far rows a little for depth.
      final double haze = (r / rows) * (night ? 0.28 : 0.20);
      final Map<int, List<Offset>> bodies = <int, List<Offset>>{};
      final Map<int, List<Offset>> heads = <int, List<Offset>>{};
      final double half = p.width / 2 / s + 1;
      double x = -half + rng.nextDouble() * 0.5;
      while (x < half) {
        final bool empty = rng.nextDouble() < 0.05;
        if (!empty) {
          final double jx = x + (rng.nextDouble() - 0.5) * 0.14;
          final int shirt = rng.nextInt(shirts.length);
          final int skin = rng.nextInt(skins.length);
          final Color sc = Color.lerp(shirts[shirt], const Color(0xFF000000), haze)!;
          final Color kc = Color.lerp(skins[skin], const Color(0xFF000000), haze)!;
          bodies.putIfAbsent(sc.toARGB32(), () => <Offset>[]).add(Offset(p.centerX + jx * s, floor.y - 0.34 * s));
          heads.putIfAbsent(kc.toARGB32(), () => <Offset>[]).add(Offset(p.centerX + jx * s, floor.y - 0.78 * s));
        }
        x += 0.44 + rng.nextDouble() * 0.10;
      }
      _dots(canvas, bodies, 0.50 * s);
      _dots(canvas, heads, 0.27 * s);
    }

    // The roof lip above the top row.
    final ScreenPoint roofLow = p.projectClamped(0, _rowY(rows - 1) + 1.2, _rowZ(rows - 1));
    final ScreenPoint roofHigh = p.projectClamped(0, standTopY + 1.6, _rowZ(rows - 1) - 1);
    final Rect roof = Rect.fromLTRB(0, roofHigh.y, p.width, roofLow.y);
    canvas.drawRect(
      roof,
      Paint()
        ..shader = Gradient.linear(
          roof.topCenter,
          roof.bottomCenter,
          night
              ? const <Color>[Color(0xFF0B101C), Color(0xFF161D2D)]
              : const <Color>[Color(0xFF6C7788), Color(0xFF8A94A5)],
        ),
    );
    if (night) {
      // A row of floodlights along the roof edge, each with a soft glow.
      final Paint bulb = Paint()..color = const Color(0xFFFFF6D6);
      final Paint glow = Paint()..color = const Color(0x33FFE9A8);
      final double y = roofLow.y - 3;
      for (double x = 14; x < p.width; x += math.max(34, p.width / 14)) {
        canvas.drawCircle(Offset(x, y), 14, glow);
        canvas.drawCircle(Offset(x, y), 3.2, bulb);
      }
    } else {
      canvas.drawLine(
        Offset(0, roofLow.y),
        Offset(p.width, roofLow.y),
        Paint()
          ..color = const Color(0x66FFFFFF)
          ..strokeWidth = 2,
      );
    }
  }

  static void _dots(Canvas canvas, Map<int, List<Offset>> groups, double diameter) {
    final double d = math.max(diameter, 1.5);
    groups.forEach((int color, List<Offset> points) {
      canvas.drawPoints(
        PointMode.points,
        points,
        Paint()
          ..color = Color(color)
          ..strokeWidth = d
          ..strokeCap = StrokeCap.round,
      );
    });
  }

  // ---- boards --------------------------------------------------------------

  static void _boards(Canvas canvas, PitchProjection p, bool night) {
    final double? s = p.scaleAt(boardZ);
    if (s == null) {
      return;
    }
    const double panel = 4.6;
    final double half = p.width / 2 / s + panel;
    final ScreenPoint top = p.projectClamped(0, boardHeight, boardZ);
    final ScreenPoint bottom = p.projectClamped(0, 0, boardZ);
    final List<Color> fills = night
        ? const <Color>[Color(0xFF123A66), Color(0xFF0E5A47), Color(0xFF3A1E5C)]
        : const <Color>[Color(0xFF1F5FA8), Color(0xFF138062), Color(0xFF6A3C96)];
    int i = 0;
    for (double x = -half - (half % panel); x < half; x += panel, i++) {
      final double left = p.centerX + x * s;
      final Rect r = Rect.fromLTRB(left, top.y, left + panel * s - 1.5, bottom.y);
      canvas.drawRect(r, Paint()..color = fills[i.abs() % fills.length]);
      canvas.drawRect(
        Rect.fromLTRB(r.left, r.top, r.right, r.top + 0.12 * s),
        Paint()..color = const Color(0x55FFFFFF),
      );
      double size = math.max(6, 0.32 * s);
      late TextPainter tp;
      for (int attempt = 0; attempt < 4; attempt++) {
        tp = TextPainter(
          text: TextSpan(
            // l10n-ok: advertising board art, a name and verse references
            text: _boardWords[i.abs() % _boardWords.length],
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w800,
              fontSize: size,
              letterSpacing: size * 0.18,
              color: const Color(0xFFFFFFFF),
            ),
          ),
          maxLines: 1,
          textDirection: TextDirection.ltr,
        )..layout();
        if (tp.width <= panel * s - 14) {
          break;
        }
        size *= 0.82;
      }
      tp.paint(canvas, Offset(r.center.dx - tp.width / 2, r.center.dy - tp.height / 2 + 0.03 * s));
    }
    // The ground shadow the boards throw.
    canvas.drawRect(
      Rect.fromLTRB(0, bottom.y, p.width, bottom.y + 0.18 * s),
      Paint()..color = const Color(0x40000000),
    );
  }

  // ---- grass ---------------------------------------------------------------

  static void _grass(Canvas canvas, PitchProjection p, AppPalette c, bool night) {
    final Color a = Color.lerp(c.pitchGrass, const Color(0xFFFFFFFF), night ? 0.0 : 0.05)!;
    final Color b = Color.lerp(c.pitchGrassAlt, const Color(0xFF000000), 0.24)!;
    final Color base = night ? Color.lerp(a, const Color(0xFF000000), 0.18)! : a;
    final Color baseAlt = night ? Color.lerp(b, const Color(0xFF000000), 0.18)! : b;
    final List<double> edges = <double>[boardZ];
    double z = 0;
    // Stripes run across the pitch, each Tuning.stripeDepth deep.
    final double first = (boardZ / Tuning.stripeDepth).floor() * Tuning.stripeDepth;
    z = first;
    final List<double> stripeEdges = <double>[];
    while (z < _nearZ) {
      stripeEdges.add(z);
      z += Tuning.stripeDepth;
    }
    stripeEdges.add(_nearZ);
    edges
      ..clear()
      ..addAll(stripeEdges);
    for (int i = 0; i < edges.length - 1; i++) {
      final double far = math.max(edges[i], boardZ);
      final double near = edges[i + 1];
      if (near <= far) {
        continue;
      }
      final ScreenPoint a1 = p.projectClamped(-Tuning.groundHalfWidth, 0, far);
      final ScreenPoint b1 = p.projectClamped(Tuning.groundHalfWidth, 0, far);
      final ScreenPoint d1 = p.projectClamped(Tuning.groundHalfWidth, 0, near);
      final ScreenPoint e1 = p.projectClamped(-Tuning.groundHalfWidth, 0, near);
      final bool even = ((edges[i] / Tuning.stripeDepth).round()).isEven;
      canvas.drawPath(
        Path()
          ..moveTo(a1.x, a1.y)
          ..lineTo(b1.x, b1.y)
          ..lineTo(d1.x, d1.y)
          ..lineTo(e1.x, e1.y)
          ..close(),
        Paint()..color = even ? base : baseAlt,
      );
    }
    // Mowing lines running away from the camera, for depth.
    final Paint mow = Paint()
      ..color = const Color(0x0DFFFFFF)
      ..strokeWidth = 1;
    for (double x = -36; x <= 36; x += 1.6) {
      final ScreenPoint far = p.projectClamped(x, 0, boardZ);
      final ScreenPoint near = p.projectClamped(x, 0, _nearZ);
      canvas.drawLine(Offset(far.x, far.y), Offset(near.x, near.y), mow);
    }
    // Light from above: brighter in the middle, a haze towards the far end.
    final ScreenPoint farEdge = p.projectClamped(0, 0, boardZ);
    final Rect field = Rect.fromLTRB(0, farEdge.y, p.width, p.height);
    canvas.drawRect(
      field,
      Paint()
        ..shader = Gradient.linear(
          field.topCenter,
          field.bottomCenter,
          <Color>[
            night ? const Color(0x33000000) : const Color(0x22FFFFFF),
            const Color(0x00000000),
            night ? const Color(0x22FFFFFF) : const Color(0x14FFFFFF),
          ],
          const <double>[0, 0.35, 1],
        ),
    );
  }

  static void _markings(Canvas canvas, PitchProjection p, AppPalette c) {
    final Paint line = Paint()
      ..color = c.pitchLine.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    void seg(double ax, double az, double bx, double bz) {
      if (az > _nearZ && bz > _nearZ) {
        return;
      }
      final ScreenPoint a = p.projectClamped(ax, 0, math.min(az, _nearZ));
      final ScreenPoint b = p.projectClamped(bx, 0, math.min(bz, _nearZ));
      line.strokeWidth = math.max(1, 0.12 * (a.scale + b.scale) / 2);
      canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), line);
    }

    const double wide = Tuning.penaltyAreaHalfWidth;
    const double six = Tuning.sixYardHalfWidth;
    seg(-Tuning.groundHalfWidth, 0, Tuning.groundHalfWidth, 0);
    seg(-wide, 0, -wide, Tuning.penaltyAreaDepth);
    seg(wide, 0, wide, Tuning.penaltyAreaDepth);
    seg(-wide, Tuning.penaltyAreaDepth, wide, Tuning.penaltyAreaDepth);
    seg(-six, 0, -six, Tuning.sixYardDepth);
    seg(six, 0, six, Tuning.sixYardDepth);
    seg(-six, Tuning.sixYardDepth, six, Tuning.sixYardDepth);

    // The arc of the penalty area, 9.15 m from the spot.
    final Path arc = Path();
    bool started = false;
    for (int i = -20; i <= 20; i++) {
      final double theta = 53.1 * math.pi / 180 * i / 20;
      final double x = 9.15 * math.sin(theta);
      final double z = Tuning.spotDistance + 9.15 * math.cos(theta);
      if (z > _nearZ) {
        continue;
      }
      final ScreenPoint s = p.projectClamped(x, 0, z);
      if (started) {
        arc.lineTo(s.x, s.y);
      } else {
        arc.moveTo(s.x, s.y);
        started = true;
      }
    }
    final ScreenPoint mid = p.projectClamped(0, 0, Tuning.spotDistance + 9.15);
    line.strokeWidth = math.max(1, 0.12 * mid.scale);
    canvas.drawPath(arc, line);

    final ScreenPoint? spot = p.project(0, 0, Tuning.spotDistance);
    if (spot != null) {
      final double r = Tuning.spotRadius * 1.4 * spot.scale;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(spot.x, spot.y), width: r * 2, height: r * 0.7),
        Paint()..color = c.pitchLine,
      );
    }
  }

  static void _vignette(Canvas canvas, PitchProjection p, bool night) {
    final Rect all = Rect.fromLTWH(0, 0, p.width, p.height);
    canvas.drawRect(
      all,
      Paint()
        ..shader = Gradient.radial(
          Offset(p.width / 2, p.height * 0.42),
          math.max(p.width, p.height) * 0.78,
          <Color>[const Color(0x00000000), Color(night ? 0x66000000 : 0x33000000)],
          const <double>[0.55, 1],
        ),
    );
  }
}
