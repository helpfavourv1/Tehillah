import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/scene3d/kit_library.dart';

/// CI probe, never shipped: times each stage of loading a kit picture and the
/// whole kit set, for every opponent shirt, to show what a new design costs.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Directionality(textDirection: TextDirection.ltr, child: ColoredBox(color: Color(0xFF203040))));
  unawaited(_run());
}

Future<void> _run() async {
  await Future<void>.delayed(const Duration(seconds: 2));
  await Scene.initializeStaticResources();
  final List<String> assets = <String>[
    'assets/models/kits/home_outfield.webp',
    'assets/models/kits/home_keeper.webp',
    ...KitLibrary.opponentShirts,
  ];
  for (final String asset in assets) {
    final Stopwatch w = Stopwatch()..start();
    final ByteData data = await rootBundle.load(asset);
    final int read = w.elapsedMilliseconds;
    final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final ui.FrameInfo frame = await codec.getNextFrame();
    final int decoded = w.elapsedMilliseconds;
    final Texture2D texture = await Texture2D.fromImage(frame.image, opaque: true);
    final int uploaded = w.elapsedMilliseconds;
    debugPrint('KIT $asset: ${data.lengthInBytes} bytes, read $read ms, decoded $decoded ms, texture $uploaded ms');
    frame.image.dispose();
    codec.dispose();
    texture.hashCode;
  }
  for (int seed = 0; seed < KitLibrary.opponentShirts.length; seed++) {
    final Stopwatch w = Stopwatch()..start();
    await KitLibrary.load(seed: seed);
    debugPrint('KIT set for seed $seed (${KitLibrary.opponentShirtFor(seed)}): ${w.elapsedMilliseconds} ms');
  }
  debugPrint('SPIKE shot: kit-probe-done');
  await Future<void>.delayed(const Duration(seconds: 6));
  debugPrint('SPIKE flow: done');
}
