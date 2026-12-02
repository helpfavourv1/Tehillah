import 'dart:async';

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:tehillah/core/input/aim_strategy.dart';
import 'package:tehillah/core/models/shot_outcome.dart';
import 'package:tehillah/core/models/shot_params.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/geometry/shot_trajectory.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/theme/tokens.dart';

/// The words an aim layer needs for screen readers.
final class AimLabels {
  const AimLabels({
    required this.area,
    required this.power,
    required this.curveLeft,
    required this.curveRight,
  });

  /// The area to drag over ("Drag to aim, hold to charge, lift to kick").
  final String area;

  /// The power meter.
  final String power;
  final String curveLeft;
  final String curveRight;
}

/// Aim, charge and curve. Drag anywhere to move the crosshair over the goal,
/// hold to fill the power meter, tap a curl button to bend the ball, lift the
/// finger to kick. A dotted line shows where the ball will go, and a ring round
/// the crosshair grows when the power is off the clean band. The crosshair is
/// where the ball ends up.
class AimLayer extends StatefulWidget {
  const AimLayer({
    required this.strategy,
    required this.projection,
    required this.labels,
    super.key,
    this.enabled = true,
    this.onRejected,
    this.nowMs,
  });

  /// A clock in milliseconds, for tests; the real one is used when null.
  final int Function()? nowMs;

  final AimStrategy strategy;
  final PitchProjection projection;
  final AimLabels labels;
  final bool enabled;
  final VoidCallback? onRejected;

  @override
  State<AimLayer> createState() => _AimLayerState();
}

class _AimLayerState extends State<AimLayer> with SingleTickerProviderStateMixin {
  static const double _gainX = 1.6;
  static const double _gainY = 1.4;

  final Stopwatch _clock = Stopwatch()..start();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  late final Ticker _ticker = createTicker((Duration _) => _frame.value++);
  int? _pointer;
  Offset _last = Offset.zero;

  int get _now => widget.nowMs?.call() ?? _clock.elapsedMilliseconds;

  @override
  void didUpdateWidget(AimLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pointer != null) {
      _abandon();
    }
  }

  void _abandon() {
    widget.strategy.cancel();
    _pointer = null;
    _ticker.stop();
    _frame.value++;
  }

  void _down(PointerDownEvent e) {
    if (!widget.enabled || _pointer != null) {
      return;
    }
    _pointer = e.pointer;
    _last = e.localPosition;
    widget.strategy.begin(_now);
    if (!_ticker.isActive) {
      unawaited(_ticker.start());
    }
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) {
      return;
    }
    final ScreenRect g = widget.projection.goalRect;
    final double halfW = math.max((g.right - g.left) / 2, 1);
    final double height = math.max(g.bottom - g.top, 1);
    final Offset d = e.localPosition - _last;
    _last = e.localPosition;
    widget.strategy.nudge(d.dx / halfW * _gainX, -d.dy / height * _gainY);
    _frame.value++;
  }

  void _up(PointerUpEvent e) {
    if (e.pointer != _pointer) {
      return;
    }
    _pointer = null;
    _ticker.stop();
    final ShotParams? shot = widget.strategy.release(_now);
    _frame.value++;
    if (shot == null) {
      widget.onRejected?.call();
    }
  }

  void _cancel(PointerCancelEvent e) {
    if (e.pointer == _pointer) {
      _abandon();
    }
  }

  void _curve(int step) {
    widget.strategy.setCurve(step);
    _frame.value++;
  }

  @override
  void dispose() {
    widget.strategy.cancel();
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppPalette c = AppTheme.of(context).palette;
    final PitchProjection p = widget.projection;
    final double meterTop = p.height * 0.715;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        Semantics(
          container: true,
          label: widget.labels.area,
          child: Listener(
            behavior: widget.enabled ? HitTestBehavior.opaque : HitTestBehavior.translucent,
            onPointerDown: _down,
            onPointerMove: _move,
            onPointerUp: _up,
            onPointerCancel: _cancel,
            child: SizedBox.expand(
              child: CustomPaint(
                painter: _AimPainter(
                  strategy: widget.strategy,
                  projection: p,
                  palette: c,
                  now: () => _now,
                  repaint: _frame,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: Sp.md + Sp.xs,
          right: Sp.md + Sp.xs,
          top: meterTop,
          height: Metrics.touchTarget + Sp.sm,
          child: ListenableBuilder(
            listenable: _frame,
            builder: (BuildContext context, Widget? _) => Row(
              children: <Widget>[
                _CurveButton(
                  left: true,
                  selected: widget.strategy.curveStep < 0,
                  label: widget.labels.curveLeft,
                  palette: c,
                  onTap: () => _curve(-1),
                ),
                const SizedBox(width: Sp.md - Sp.xs),
                Expanded(
                  child: Semantics(
                    label: widget.labels.power,
                    value: '${(widget.strategy.chargeAt(_now) * 100).round()}%',
                    child: SizedBox(
                      height: Sp.lg,
                      child: CustomPaint(
                        painter: _MeterPainter(
                          strategy: widget.strategy,
                          palette: c,
                          now: () => _now,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: Sp.md - Sp.xs),
                _CurveButton(
                  left: false,
                  selected: widget.strategy.curveStep > 0,
                  label: widget.labels.curveRight,
                  palette: c,
                  onTap: () => _curve(1),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The crosshair, the ring of doubt and the dotted path of the ball.
class _AimPainter extends CustomPainter {
  _AimPainter({
    required this.strategy,
    required this.projection,
    required this.palette,
    required this.now,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final AimStrategy strategy;
  final PitchProjection projection;
  final AppPalette palette;
  final int Function() now;

  @override
  void paint(Canvas canvas, Size size) {
    final PitchProjection p = projection;
    final double power = strategy.isCharging
        ? strategy.chargeAt(now())
        : strategy.config.sweetPower;
    final ShotParams params = strategy.paramsFor(power);
    final GoalPoint end = (
      x: strategy.aimX * Tuning.halfGoal,
      y: strategy.aimY * Tuning.goalHeight,
    );
    final ScreenPoint? target = p.project(end.x, end.y, 0);
    if (target == null) {
      return;
    }

    // The path: dots from the ball to where it ends.
    final GoalPoint landing = ShotTrajectory.targetFor(params, ShotResult.goal);
    final Paint dot = Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.9);
    for (int i = 1; i <= 16; i++) {
      final double u = 0.08 + 0.88 * i / 16;
      final WorldPoint w = ShotTrajectory.flightAt(params, landing, u);
      final ScreenPoint? s = p.project(w.x, w.y, w.z);
      if (s != null) {
        canvas.drawCircle(Offset(s.x, s.y), math.max(1.6, 0.045 * s.scale), dot);
      }
    }

    // The doubt ring: wider when the power is off the clean band.
    final double excess = math.max(
      (power - strategy.config.sweetPower).abs() - strategy.config.sweetHalfWidth,
      0,
    );
    final double sweetMetres = 0.20 + 1.5 * excess;
    final Offset centre = Offset(target.x, target.y);
    canvas.drawCircle(
      centre,
      sweetMetres * target.scale,
      Paint()
        ..color = (excess > 0 ? palette.warning : palette.accent).withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // The crosshair.
    final double r = 0.34 * target.scale;
    final Paint ink = Paint()
      ..color = palette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(centre, r, ink);
    canvas.drawLine(centre + Offset(-r * 1.55, 0), centre + Offset(-r * 0.55, 0), ink);
    canvas.drawLine(centre + Offset(r * 0.55, 0), centre + Offset(r * 1.55, 0), ink);
    canvas.drawLine(centre + Offset(0, -r * 1.55), centre + Offset(0, -r * 0.55), ink);
    canvas.drawLine(centre + Offset(0, r * 0.55), centre + Offset(0, r * 1.55), ink);
    canvas.drawCircle(centre, 2.5, Paint()..color = palette.accent);
  }

  @override
  bool shouldRepaint(_AimPainter old) => old.palette != palette || old.projection != projection;
}

/// The power meter: a track with the clean band marked and a fill that grows
/// while the finger is down.
class _MeterPainter extends CustomPainter {
  _MeterPainter({required this.strategy, required this.palette, required this.now});

  final AimStrategy strategy;
  final AppPalette palette;
  final int Function() now;

  @override
  void paint(Canvas canvas, Size size) {
    final double h = size.height;
    final RRect track = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(h / 2));
    canvas.drawRRect(track, Paint()..color = palette.bgSecondary);
    canvas.drawRRect(
      track,
      Paint()
        ..color = palette.borderSubtle
        ..style = PaintingStyle.stroke
        ..strokeWidth = Metrics.hairline,
    );
    final AimConfig cfg = strategy.config;
    final double bandLeft = (cfg.sweetPower - cfg.sweetHalfWidth) * size.width;
    final double bandRight = (cfg.sweetPower + cfg.sweetHalfWidth) * size.width;
    canvas.save();
    canvas.clipRRect(track);
    canvas.drawRect(
      Rect.fromLTRB(bandLeft, 0, bandRight, h),
      Paint()..color = palette.success.withValues(alpha: 0.30),
    );
    final double charge = strategy.chargeAt(now());
    if (charge > 0) {
      final bool sweet = strategy.isSweet(charge);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, charge * size.width, h),
        Paint()..color = sweet ? palette.success : (charge > cfg.sweetPower ? palette.warning : palette.accent),
      );
    }
    canvas.restore();
    // Ticks at the two ends of the clean band.
    final Paint tick = Paint()
      ..color = palette.textTertiary
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(bandLeft, 3), Offset(bandLeft, h - 3), tick);
    canvas.drawLine(Offset(bandRight, 3), Offset(bandRight, h - 3), tick);
  }

  @override
  bool shouldRepaint(_MeterPainter old) => true;
}

/// A card-style button that bends the ball to the left or the right. The chosen
/// one is filled; tapping it again clears the curve.
class _CurveButton extends StatefulWidget {
  const _CurveButton({
    required this.left,
    required this.selected,
    required this.label,
    required this.palette,
    required this.onTap,
  });

  final bool left;
  final bool selected;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  State<_CurveButton> createState() => _CurveButtonState();
}

class _CurveButtonState extends State<_CurveButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final AppPalette c = widget.palette;
    return Semantics(
      button: true,
      selected: widget.selected,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: Opacity(
          opacity: _pressed ? Metrics.pressedOpacity : 1,
          child: Container(
            width: Metrics.touchTarget + Sp.sm,
            height: Metrics.touchTarget + Sp.sm,
            decoration: BoxDecoration(
              color: widget.selected ? c.accent : c.bgSecondary,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(color: c.borderSubtle, width: Metrics.hairline),
            ),
            child: CustomPaint(
              painter: _CurveGlyph(
                left: widget.left,
                color: widget.selected ? c.onAccent : c.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A curved arrow, bending to the left or the right.
class _CurveGlyph extends CustomPainter {
  _CurveGlyph({required this.left, required this.color});

  final bool left;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double m = left ? -1 : 1;
    final double cx = w / 2;
    final Path path = Path()
      ..moveTo(cx - m * w * 0.14, h * 0.76)
      ..cubicTo(cx - m * w * 0.14, h * 0.40, cx + m * w * 0.02, h * 0.30, cx + m * w * 0.22, h * 0.26);
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.25
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, stroke);
    final Offset tip = Offset(cx + m * w * 0.22, h * 0.26);
    canvas.drawLine(tip, tip + Offset(-m * w * 0.12, -h * 0.13), stroke);
    canvas.drawLine(tip, tip + Offset(-m * w * 0.15, h * 0.10), stroke);
  }

  @override
  bool shouldRepaint(_CurveGlyph old) => old.left != left || old.color != color;
}
