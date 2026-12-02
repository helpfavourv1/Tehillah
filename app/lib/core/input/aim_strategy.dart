import 'dart:async';
import 'dart:math' as math;

import 'package:tehillah/core/input/shot_input_strategy.dart';
import 'package:tehillah/core/models/shot_params.dart';

/// Tuning for aim and charge. Times are milliseconds.
final class AimConfig {
  const AimConfig({
    this.fullChargeMs = 1300,
    this.minChargeMs = 140,
    this.sweetPower = 0.78,
    this.sweetHalfWidth = 0.18,
    this.curveAmount = 0.7,
    this.curveShift = 0.30,
    this.startAimX = 0.0,
    this.startAimY = 0.42,
  });

  /// Holding this long gives full power.
  final int fullChargeMs;

  /// Letting go sooner than this is a tap and kicks nothing.
  final int minChargeMs;

  /// The power at which the kick is cleanest, and how far either side of it
  /// still counts as clean. The match rules use the same numbers.
  final double sweetPower;
  final double sweetHalfWidth;

  /// How much curve one curve button gives (the full range is 1).
  final double curveAmount;

  /// How far, in goal half-widths, a full curve moves where the ball ends. The
  /// match rules use the same number.
  final double curveShift;

  /// Where the crosshair starts for every kick.
  final double startAimX;
  final double startAimY;
}

/// Aim, charge, curve: the player moves a crosshair over the goal by dragging,
/// holds to charge the power, picks a curl to the left or right, and lets go to
/// kick.
///
/// The crosshair is where the ball is meant to END, so the strategy works out
/// the direction to send it so that the curve brings it there. Call [begin]
/// when a finger goes down, [nudge] as it moves and [release] when it lifts;
/// [release] returns the shot or null when the press was too short, and also
/// sends it on [shots].
final class AimStrategy implements ShotInputStrategy {
  AimStrategy({this.config = const AimConfig()})
      : _aimX = config.startAimX,
        _aimY = config.startAimY;

  final AimConfig config;
  final StreamController<ShotParams> _controller =
      StreamController<ShotParams>.broadcast(sync: true);

  double _aimX;
  double _aimY;
  int _curveStep = 0;
  int? _downMs;

  @override
  Stream<ShotParams> get shots => _controller.stream;

  /// Where the ball is meant to end, across the goal, -1 (left post) to 1.
  double get aimX => _aimX;

  /// Where the ball is meant to end, up the goal, 0 (grass) to 1 (crossbar).
  double get aimY => _aimY;

  /// -1 curls left, 0 straight, 1 curls right.
  int get curveStep => _curveStep;

  /// The curve the rules receive, from -1 to 1.
  double get curve => _curveStep * config.curveAmount;

  bool get isCharging => _downMs != null;

  /// Resets the crosshair for a new kick.
  void reset() {
    _aimX = config.startAimX;
    _aimY = config.startAimY;
    _curveStep = 0;
    _downMs = null;
  }

  /// A finger went down: the charge starts.
  void begin(int timeMs) {
    _downMs ??= timeMs;
  }

  /// Moves the crosshair by [dx] across the goal and [dy] up it, in the goal's
  /// own units (a half-width, a full height).
  void nudge(double dx, double dy) {
    _aimX = (_aimX + dx).clamp(-1.0, 1.0).toDouble();
    _aimY = (_aimY + dy).clamp(0.0, 1.0).toDouble();
  }

  /// Sets the curve: [step] is -1, 0 or 1. Choosing the one already chosen
  /// clears it.
  void setCurve(int step) {
    final int s = step.clamp(-1, 1);
    _curveStep = _curveStep == s ? 0 : s;
  }

  /// How full the charge is at [timeMs], 0 to 1.
  double chargeAt(int timeMs) {
    final int? down = _downMs;
    if (down == null) {
      return 0;
    }
    return (math.max(timeMs - down, 0) / config.fullChargeMs).clamp(0.0, 1.0).toDouble();
  }

  /// True when [power] is within the clean band.
  bool isSweet(double power) => (power - config.sweetPower).abs() <= config.sweetHalfWidth;

  /// The shot for the crosshair, curve and [power] now, without sending it.
  ShotParams paramsFor(double power) {
    final double direction = (_aimX - curve * config.curveShift).clamp(-1.0, 1.0).toDouble();
    return ShotParams(
      direction: direction,
      elevation: _aimY,
      power: power.clamp(0.0, 1.0).toDouble(),
      curve: curve,
    );
  }

  /// The finger lifted. Returns the shot, or null for a tap that was too short.
  ShotParams? release(int timeMs) {
    final int? down = _downMs;
    _downMs = null;
    if (down == null || timeMs - down < config.minChargeMs) {
      return null;
    }
    final ShotParams shot = paramsFor(_chargeFor(down, timeMs));
    _controller.add(shot);
    return shot;
  }

  double _chargeFor(int down, int up) =>
      ((up - down) / config.fullChargeMs).clamp(0.0, 1.0).toDouble();

  /// The press was interrupted (a call, the app going away): nothing is kicked.
  void cancel() {
    _downMs = null;
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
