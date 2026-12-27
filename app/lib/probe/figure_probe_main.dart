import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' hide Animation;
import 'package:flutter_scene/scene.dart';

/// CI probe, never shipped: times each stage of loading the figure model, to
/// find where the load time goes.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Directionality(textDirection: TextDirection.ltr, child: ColoredBox(color: Color(0xFF203040))));
  unawaited(_run());
}

int _worstGapMs = 0;
DateTime _last = DateTime.now();

Future<T> _timed<T>(String name, Future<T> Function() body) async {
  _worstGapMs = 0;
  final Stopwatch w = Stopwatch()..start();
  final T value = await body();
  debugPrint('FIG $name: ${w.elapsedMilliseconds} ms (worst UI gap ${_worstGapMs} ms)');
  return value;
}

Future<void> _run() async {
  Timer.periodic(const Duration(milliseconds: 50), (Timer t) {
    final DateTime now = DateTime.now();
    final int gap = now.difference(_last).inMilliseconds;
    _last = now;
    if (gap > _worstGapMs) {
      _worstGapMs = gap;
    }
  });
  await Future<void>.delayed(const Duration(seconds: 2));
  await _timed('compute no-op', () => compute<int, int>((int x) => x + 1, 1));
  await _timed('static resources', () => Scene.initializeStaticResources());
  final ByteData data = await _timed('read figure bytes', () => rootBundle.load('assets/models/figure_shooter.glb'));
  final Uint8List bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  final Node a = await _timed('fromGlbBytes (1st)', () => Node.fromGlbBytes(bytes, maxTextureSize: 1024));
  await _timed('animation clips', () async {
    int n = 0;
    for (final Animation animation in a.parsedAnimations) {
      a.createAnimationClip(animation)
        ..loop = false
        ..playing = false
        ..weight = 0;
      n++;
    }
    debugPrint('FIG clips made: $n');
  });
  await _timed('fromGlbBytes (2nd)', () => Node.fromGlbBytes(bytes, maxTextureSize: 1024));
  await _timed('clone', () async => a.clone());
  await _timed('stadium', () => Node.fromGlbAsset('assets/models/stadium.glb', maxTextureSize: 1024));
  debugPrint('SPIKE shot: figure-probe-done');
  await Future<void>.delayed(const Duration(seconds: 6));
  debugPrint('SPIKE flow: done');
}
