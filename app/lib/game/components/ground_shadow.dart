import 'dart:ui';

/// A soft contact shadow on the grass: three nested ovals, no blur filter, so
/// it costs almost nothing.
abstract final class GroundShadow {
  static void paint(Canvas canvas, Offset ground, double width) {
    final double w = width < 2 ? 2 : width;
    for (int i = 0; i < 3; i++) {
      final double f = 1 - i * 0.28;
      canvas.drawOval(
        Rect.fromCenter(center: ground, width: w * f, height: w * f * 0.28),
        Paint()..color = const Color(0x22000000),
      );
    }
  }
}
