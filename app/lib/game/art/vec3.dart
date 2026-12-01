import 'dart:math' as math;

/// A point or direction in a body's own frame, in metres: `x` to the right of
/// the screen, `y` up from the grass and `z` the way the body faces.
final class V3 {
  const V3(this.x, this.y, this.z);

  static const V3 zero = V3(0, 0, 0);

  final double x;
  final double y;
  final double z;

  V3 operator +(V3 o) => V3(x + o.x, y + o.y, z + o.z);
  V3 operator -(V3 o) => V3(x - o.x, y - o.y, z - o.z);
  V3 scale(double s) => V3(x * s, y * s, z * s);

  double get length => math.sqrt(x * x + y * y + z * z);

  double dot(V3 o) => x * o.x + y * o.y + z * o.z;

  V3 normalized() {
    final double l = length;
    return l < 1e-9 ? zero : V3(x / l, y / l, z / l);
  }

  /// Turns the point about the z axis through [pivot] by [angle] radians
  /// (positive turns towards +x at the top).
  V3 rolled(double angle, V3 pivot) {
    final double c = math.cos(angle);
    final double s = math.sin(angle);
    final double dx = x - pivot.x;
    final double dy = y - pivot.y;
    return V3(pivot.x + dx * c + dy * s, pivot.y - dx * s + dy * c, z);
  }

  static V3 lerp(V3 a, V3 b, double t) =>
      V3(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t);

  @override
  bool operator ==(Object other) =>
      other is V3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'V3($x, $y, $z)';
}

/// The two joints of a limb that has been solved to reach a target.
typedef Limb = ({V3 mid, V3 end});

/// Two-bone inverse kinematics: the limb starts at [root], its bones are
/// [l1] and [l2] long, it reaches for [target], and the middle joint (knee or
/// elbow) bends towards [pole]. A target out of reach is met as far as the
/// bones go.
Limb solveLimb(V3 root, V3 target, double l1, double l2, V3 pole) {
  final V3 d = target - root;
  final double raw = d.length;
  final V3 dir = raw < 1e-9 ? const V3(0, -1, 0) : d.scale(1 / raw);
  final double dist = raw.clamp((l1 - l2).abs() + 1e-4, l1 + l2 - 1e-4).toDouble();
  final double a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist);
  final double h = math.sqrt(math.max(l1 * l1 - a * a, 0));
  V3 side = pole - dir.scale(pole.dot(dir));
  if (side.length < 1e-6) {
    side = const V3(0, 0, 1) - dir.scale(dir.z);
  }
  side = side.normalized();
  return (
    mid: root + dir.scale(a) + side.scale(h),
    end: root + dir.scale(dist),
  );
}
