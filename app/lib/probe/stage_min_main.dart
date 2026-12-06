import 'dart:async';

import 'package:flutter/widgets.dart' hide Animation;
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/scene3d/pitch_builder.dart';
import 'package:tehillah/game/scene3d/pitch_camera.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// CI probe, never shipped: only the pitch, goal and stadium model, no
/// figures, no Flame. Separates "3D cannot start" from "something we load".
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('SPIKE min: main');
  runApp(const _Min());
}

class _Min extends StatefulWidget {
  const _Min();

  @override
  State<_Min> createState() => _MinState();
}

class _MinState extends State<_Min> {
  final Scene _scene = Scene();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    debugPrint('SPIKE min: init');
    await Scene.initializeStaticResources();
    debugPrint('SPIKE min: init ok');
    PitchBuilder.build(_scene);
    try {
      _scene.add(await Node.fromGlbAsset('assets/models/stadium.glb', maxTextureSize: 1024));
      debugPrint('SPIKE min: stadium ok');
    } on Object catch (error) {
      debugPrint('SPIKE min: stadium failed $error');
    }
    if (mounted) {
      setState(() => _ready = true);
      debugPrint('SPIKE clips: min ready');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFF203040),
        child: _ready
            ? LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) {
                  final PitchProjection p = PitchProjection.fit(box.maxWidth, box.maxHeight);
                  return SceneView(
                    _scene,
                    cameraBuilder: (Duration t) {
                      final double sec = (t.inMicroseconds / 1e6) % 12;
                      if (sec < 4) {
                        return PitchCamera(p);
                      }
                      if (sec < 8) {
                        return PerspectiveCamera(
                          fovRadiansY: 0.9,
                          position: vm.Vector3(40, 30, -45),
                          target: vm.Vector3(0, 2, -5),
                        );
                      }
                      return PerspectiveCamera(
                        fovRadiansY: 0.8,
                        position: vm.Vector3(5, 1.6, -9),
                        target: vm.Vector3(0, 1.2, 0),
                      );
                    },
                  );
                },
              )
            : const SizedBox.expand(),
      ),
    );
  }
}
