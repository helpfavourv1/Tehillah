import 'package:flutter/widgets.dart' hide Animation;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// Throw-away 3D spike: pitch, goal, ball, a rigged player and keeper from the
/// baked GLB, driven by a looping scripted penalty. Never shipped in the app.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _SpikeApp());
}

class _SpikeApp extends StatelessWidget {
  const _SpikeApp();

  @override
  Widget build(BuildContext context) {
    return const Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(color: Color(0xFF101418), child: _SpikeView()),
    );
  }
}

class _SpikeView extends StatefulWidget {
  const _SpikeView();

  @override
  State<_SpikeView> createState() => _SpikeViewState();
}

class _SpikeViewState extends State<_SpikeView> {
  static const double _goalZ = 11.0;
  static const double _cycle = 9.0;

  final Scene _scene = Scene();
  bool _ready = false;
  String _failure = '';

  late Node _player;
  late Node _keeper;
  late Node _ball;
  AnimationClip? _playerStand;
  AnimationClip? _playerKick;
  AnimationClip? _keeperIdle;
  AnimationClip? _keeperDive;
  int _phase = -1;

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void dispose() {
    _scene.dispose();
    super.dispose();
  }

  Future<void> _build() async {
    try {
      await Scene.initializeStaticResources();
      _scene.skybox = Skybox(
        GradientSkySource(
          zenithColor: vm.Vector3(0.06, 0.16, 0.42),
          horizonColor: vm.Vector3(0.50, 0.62, 0.80),
          groundColor: vm.Vector3(0.10, 0.22, 0.08),
          sunDirection: vm.Vector3(-0.35, 0.55, -0.4),
        ),
      );
      _scene.directionalLight = DirectionalLight(
        direction: vm.Vector3(-0.35, -0.8, 0.45),
        intensity: 2.4,
        castsShadow: true,
        shadowMaxDistance: 40,
        shadowMapResolution: 1024,
        shadowCascadeCount: 2,
      );
      _scene.fog
        ..enabled = true
        ..mode = FogMode.linear
        ..color = vm.Vector3(0.50, 0.62, 0.80)
        ..start = 25
        ..end = 120;

      final PhysicallyBasedMaterial grass = PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(0.09, 0.33, 0.10, 1)
        ..roughnessFactor = 0.95
        ..metallicFactor = 0;
      final PhysicallyBasedMaterial grassLight = PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(0.12, 0.40, 0.13, 1)
        ..roughnessFactor = 0.95
        ..metallicFactor = 0;
      for (int i = 0; i < 12; i++) {
        final Node strip = Node(
          mesh: Mesh(
            PlaneGeometry(width: 80, depth: 5),
            i.isEven ? grass : grassLight,
          ),
        )..position = vm.Vector3(0, 0, -20.0 + i * 5.0 + 2.5);
        _scene.add(strip);
      }

      final PhysicallyBasedMaterial white = PhysicallyBasedMaterial()
        ..baseColorFactor = vm.Vector4(0.95, 0.95, 0.95, 1)
        ..roughnessFactor = 0.4
        ..metallicFactor = 0;
      _scene.add(
        Node(mesh: Mesh(CuboidGeometry(vm.Vector3(7.32, 0.12, 0.12)), white))
          ..position = vm.Vector3(0, 2.44, _goalZ),
      );
      for (final double x in <double>[-3.66, 3.66]) {
        _scene.add(
          Node(mesh: Mesh(CylinderGeometry(bottomRadius: 0.06, topRadius: 0.06, height: 2.44), white))
            ..position = vm.Vector3(x, 1.22, _goalZ),
        );
      }
      _scene.add(
        Node(
          mesh: Mesh(
            PlaneGeometry(width: 7.32, depth: 2.44),
            PhysicallyBasedMaterial()
              ..baseColorFactor = vm.Vector4(0.9, 0.9, 0.9, 0.22)
              ..alphaMode = AlphaMode.blend
              ..doubleSided = true,
          ),
        )
          ..position = vm.Vector3(0, 1.22, _goalZ + 1.4)
          ..rotation = vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), 1.5707963),
      );

      _ball = Node(
        mesh: Mesh(
          SphereGeometry(radius: 0.11, segments: 24, rings: 12),
          PhysicallyBasedMaterial()
            ..baseColorFactor = vm.Vector4(0.97, 0.97, 0.97, 1)
            ..roughnessFactor = 0.5
            ..metallicFactor = 0,
        ),
      )..position = vm.Vector3(0, 0.11, 0);
      _scene.add(_ball);

      _player = await Node.fromGlbAsset('assets/models/outfield.glb', maxTextureSize: 1024);
      _keeper = await Node.fromGlbAsset('assets/models/keeper.glb', maxTextureSize: 1024);
      _scene.add(_player);
      _scene.add(_keeper);
      _player.position = vm.Vector3(0.4768, 0, -1.8347);
      _keeper
        ..position = vm.Vector3(0.14, 0, _goalZ - 0.12)
        ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), 3.14159265);
      debugPrint(
        'SPIKE clips: ${_player.parsedAnimations.map<String>((Animation a) => a.name).join(',')}',
      );
      _playerStand = _clip(_player, 'stand', loop: true);
      _playerKick = _clip(_player, 'penalty_kick');
      _keeperIdle = _clip(_keeper, 'gk_idle', loop: true);
      _keeperDive = _clip(_keeper, 'gk_dive');
      if (!mounted) {
        return;
      }
      setState(() => _ready = true);
    } on Object catch (error, stack) {
      debugPrint('SPIKE FAILED: $error\n$stack');
      if (mounted) {
        setState(() => _failure = error.toString());
      }
    }
  }

  AnimationClip? _clip(Node node, String name, {bool loop = false}) {
    final Animation? animation = node.findAnimationByName(name);
    if (animation == null) {
      debugPrint('SPIKE missing clip $name');
      return null;
    }
    final AnimationClip clip = node.createAnimationClip(animation)..loop = loop;
    return clip;
  }

  void _setPhase(int phase) {
    if (phase == _phase) {
      return;
    }
    _phase = phase;
    switch (phase) {
      case 0:
        _ball.position = vm.Vector3(0, 0.11, 0);
        _playerKick?.stop();
        _keeperDive?.stop();
        _playerStand?.replay();
        _keeperIdle?.replay();
      case 1:
        _playerStand?.stop();
        _playerKick?.replay();
      case 2:
        _keeperIdle?.stop();
        _keeperDive?.replay();
    }
  }

  void _tick(Duration elapsed, double dt) {
    if (!_ready) {
      return;
    }
    final double t = (elapsed.inMicroseconds / 1e6) % _cycle;
    _setPhase(t < 3.0 ? 0 : (t < 3.67 ? 1 : 2));
    if (t >= 3.67) {
      final double f = ((t - 3.67) / 0.75).clamp(0.0, 1.0);
      final double arc = 4 * f * (1 - f) * 0.9;
      _ball.position = vm.Vector3(2.4 * f, 0.11 + 1.6 * f + arc, _goalZ * f);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failure.isNotEmpty) {
      return const ColoredBox(color: Color(0xFF8B0000), child: SizedBox.expand());
    }
    if (!_ready) {
      return const SizedBox.expand();
    }
    return SceneView(
      _scene,
      onTick: _tick,
      cameraBuilder: (Duration elapsed) {
        final double t = (elapsed.inMicroseconds / 1e6) % _cycle;
        if (t < 3.0) {
          return PerspectiveCamera(
            fovRadiansY: 0.62,
            position: vm.Vector3(0.0, 2.6, -11.5),
            target: vm.Vector3(0.0, 1.0, _goalZ),
          );
        }
        if (t < 6.0) {
          return PerspectiveCamera(
            fovRadiansY: 0.78,
            position: vm.Vector3(-4.5, 1.7, -4.0),
            target: vm.Vector3(0.3, 1.0, 4.5),
          );
        }
        return PerspectiveCamera(
          fovRadiansY: 0.6,
          position: vm.Vector3(-2.5, 1.5, 6.0),
          target: vm.Vector3(0.5, 1.0, _goalZ),
        );
      },
    );
  }
}
