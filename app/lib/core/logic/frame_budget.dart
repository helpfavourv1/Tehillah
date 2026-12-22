/// Decides, from the time each frame took, whether a device is too slow for
/// the full picture. Pure logic: the 3D stage feeds it frame times and acts on
/// the answer.
///
/// The first [warmupFrames] are ignored (shaders compile and textures upload
/// then). After that the frame times are averaged in windows of [windowFrames];
/// the first window whose average is slower than [slowSeconds] trips the
/// budget, once. A healthy device is checked for [windows] windows and then
/// left alone. A frame longer than [stallSeconds] (a screen change, a dialog)
/// counts as [stallSeconds], so one pause cannot trip the budget by itself
/// while a device that is slow on every frame still does.
final class FrameBudget {
  FrameBudget({
    this.warmupFrames = 45,
    this.windowFrames = 90,
    this.windows = 4,
    this.slowSeconds = 0.034,
    this.stallSeconds = 0.5,
    this.warmupLimitSeconds = 4,
  })  : assert(warmupFrames >= 0),
        assert(windowFrames > 0),
        assert(windows > 0);

  final int warmupFrames;
  final int windowFrames;
  final int windows;
  final double slowSeconds;
  final double stallSeconds;

  /// If the warm-up frames alone take longer than this, the device is far too
  /// slow to wait for the measured windows.
  final double warmupLimitSeconds;

  int _seen = 0;
  int _inWindow = 0;
  int _windowsDone = 0;
  double _sum = 0;
  double _warmupSum = 0;
  bool _tripped = false;

  /// True once the device has been judged slow.
  bool get tripped => _tripped;

  /// True once the budget has nothing more to decide.
  bool get finished => _tripped || _windowsDone >= windows;

  /// Adds one frame time in seconds. Returns true exactly once: on the frame
  /// that completes the first slow window.
  bool add(double frameSeconds) {
    if (finished || frameSeconds <= 0) {
      return false;
    }
    if (_seen < warmupFrames) {
      _seen++;
      _warmupSum += frameSeconds > stallSeconds ? stallSeconds : frameSeconds;
      if (_warmupSum > warmupLimitSeconds) {
        _tripped = true;
        return true;
      }
      return false;
    }
    _sum += frameSeconds > stallSeconds ? stallSeconds : frameSeconds;
    _inWindow++;
    if (_inWindow < windowFrames) {
      return false;
    }
    final double average = _sum / _inWindow;
    _sum = 0;
    _inWindow = 0;
    _windowsDone++;
    if (average > slowSeconds) {
      _tripped = true;
      return true;
    }
    return false;
  }
}
