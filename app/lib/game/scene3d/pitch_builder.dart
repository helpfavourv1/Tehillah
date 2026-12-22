import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/scene3d/scene_space.dart';
import 'package:tehillah/game/scene3d/stadium_crowd.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The parts of the pitch the match needs to move after it is built.
final class PitchParts {
  const PitchParts({required this.ball, required this.net});

  final Node ball;

  /// Everything that belongs to the net, shaken when a goal goes in.
  final Node net;
}

/// Builds the static world: grass, markings, goal, net, boards and stands.
/// Dimensions come from [Tuning]; Z is converted through [SceneSpace].
abstract final class PitchBuilder {
  static const double _lineWidth = 0.12;
  static const double _standHalfWidth = 35;

  static PitchParts build(Scene scene) {
    scene.skybox = Skybox(
      GradientSkySource(
        zenithColor: vm.Vector3(0.06, 0.16, 0.42),
        horizonColor: vm.Vector3(0.50, 0.62, 0.80),
        groundColor: vm.Vector3(0.10, 0.22, 0.08),
        sunDirection: vm.Vector3(0.3, 0.55, -0.4),
      ),
    );
    scene.directionalLight = DirectionalLight(
      direction: vm.Vector3(0.30, -0.80, 0.50),
      intensity: 2.3,
      castsShadow: true,
      shadowMaxDistance: 40,
      shadowMapResolution: 1024,
      shadowCascadeCount: 2,
    );
    scene.environmentIntensity = 0.85;
    scene.fog
      ..enabled = true
      ..mode = FogMode.linear
      ..color = vm.Vector3(0.50, 0.62, 0.80)
      ..start = 30
      ..end = 140;

    _grass(scene);
    _markings(scene);
    _goalFrame(scene);
    final Node net = _net(scene);
    _boards(scene);

    final Node ball = Node(
      mesh: Mesh(
        SphereGeometry(radius: Tuning.ballRadius * Tuning.ballDrawScale, segments: 24, rings: 12),
        _flat(1, 1, 1, 0.45),
      ),
    )..position = vm.Vector3(0, Tuning.ballRadius, SceneSpace.z(Tuning.spotDistance));
    scene.add(ball);
    return PitchParts(ball: ball, net: net);
  }

  /// Takes the shadow pass out of the picture, which is the single costliest
  /// thing a weak GPU draws.
  static void dropShadows(Scene scene) {
    scene.directionalLight = DirectionalLight(
      direction: vm.Vector3(0.30, -0.80, 0.50),
      intensity: 2.3,
    );
  }

  /// Loads the stadium model and seats a crowd in it. Throws if the model
  /// cannot load.
  static Future<StadiumCrowd> addStadium(Scene scene, String asset) async {
    scene.add(await Node.fromGlbAsset(asset, maxTextureSize: 1024));
    return StadiumCrowd.build(scene, seed: 11);
  }

  /// Paints the panels on the ball.
  static void texturize(Node ball, Texture2D texture) {
    final Material material = ball.mesh!.primitives.first.material;
    if (material is PhysicallyBasedMaterial) {
      material.baseColorTexture = texture;
    }
  }

  static PhysicallyBasedMaterial _flat(double r, double g, double b, [double rough = 0.8]) {
    return PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(r, g, b, 1)
      ..roughnessFactor = rough
      ..metallicFactor = 0;
  }

  static Node _box(double w, double h, double d, PhysicallyBasedMaterial m, double x, double y, double z) {
    return Node(mesh: Mesh(CuboidGeometry(vm.Vector3(w, h, d)), m))..position = vm.Vector3(x, y, z);
  }

  static void _grass(Scene scene) {
    final PhysicallyBasedMaterial dark = _flat(0.045, 0.24, 0.06, 0.95);
    final PhysicallyBasedMaterial light = _flat(0.075, 0.33, 0.085, 0.95);
    final int stripes = ((Tuning.cameraZ + Tuning.groundBehindGoal) / Tuning.stripeDepth).ceil() + 1;
    for (int i = 0; i < stripes; i++) {
      final double z = SceneSpace.z(Tuning.cameraZ + 3) + (i + 0.5) * Tuning.stripeDepth;
      scene.add(
        Node(
          mesh: Mesh(
            PlaneGeometry(width: Tuning.groundHalfWidth * 2, depth: Tuning.stripeDepth),
            i.isEven ? dark : light,
          ),
        )..position = vm.Vector3(0, 0, z),
      );
    }
    scene.add(
      Node(mesh: Mesh(PlaneGeometry(width: 400, depth: 400), _flat(0.07, 0.24, 0.08, 1)))
        ..position = vm.Vector3(0, -0.03, 0),
    );
  }

  static void _markings(Scene scene) {
    final PhysicallyBasedMaterial white = _flat(0.93, 0.93, 0.93, 0.7);
    void line(double cx, double gz, double w, double d) {
      scene.add(_box(w, 0.02, d, white, cx, 0.011, SceneSpace.z(gz)));
    }

    const double half = 34;
    line(0, 0, half * 2, _lineWidth);
    line(0, Tuning.sixYardDepth, Tuning.sixYardHalfWidth * 2, _lineWidth);
    line(-Tuning.sixYardHalfWidth, Tuning.sixYardDepth / 2, _lineWidth, Tuning.sixYardDepth);
    line(Tuning.sixYardHalfWidth, Tuning.sixYardDepth / 2, _lineWidth, Tuning.sixYardDepth);
    line(0, Tuning.penaltyAreaDepth, Tuning.penaltyAreaHalfWidth * 2, _lineWidth);
    line(-Tuning.penaltyAreaHalfWidth, Tuning.penaltyAreaDepth / 2, _lineWidth, Tuning.penaltyAreaDepth);
    line(Tuning.penaltyAreaHalfWidth, Tuning.penaltyAreaDepth / 2, _lineWidth, Tuning.penaltyAreaDepth);
    scene.add(
      Node(mesh: Mesh(CylinderGeometry(bottomRadius: Tuning.spotRadius, topRadius: Tuning.spotRadius, height: 0.02), white))
        ..position = vm.Vector3(0, 0.011, SceneSpace.z(Tuning.spotDistance)),
    );
    const double arcRadius = 9.15;
    const int pieces = 24;
    for (int i = 0; i < pieces; i++) {
      final double a = -0.93 + 1.86 * (i + 0.5) / pieces;
      final double gx = arcRadius * math.sin(a);
      final double gz = Tuning.spotDistance + arcRadius * math.cos(a);
      if (gz < Tuning.penaltyAreaDepth) {
        continue;
      }
      scene.add(
        _box(_lineWidth, 0.02, 0.6, white, gx, 0.011, SceneSpace.z(gz))
          ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), -a),
      );
    }
  }

  static void _goalFrame(Scene scene) {
    final PhysicallyBasedMaterial white = _flat(0.95, 0.95, 0.95, 0.4);
    final double r = Tuning.postThickness / 2;
    for (final double x in <double>[-Tuning.halfGoal, Tuning.halfGoal]) {
      scene.add(
        Node(mesh: Mesh(CylinderGeometry(bottomRadius: r, topRadius: r, height: Tuning.goalHeight), white))
          ..position = vm.Vector3(x, Tuning.goalHeight / 2, 0),
      );
    }
    scene.add(_box(Tuning.goalWidth + Tuning.postThickness, Tuning.postThickness, Tuning.postThickness, white, 0, Tuning.goalHeight, 0));
  }

  static Node _net(Scene scene) {
    final PhysicallyBasedMaterial mat = _flat(0.84, 0.86, 0.88, 0.9);
    final Node net = Node();
    const double t = 0.025;
    const double depth = Tuning.netDepth;
    const double h = Tuning.goalHeight;
    const double w = Tuning.goalWidth;
    for (int i = 0; i <= 12; i++) {
      net.add(_box(t, h, t, mat, -w / 2 + i * w / 12, h / 2, depth));
    }
    for (int i = 1; i <= 5; i++) {
      net.add(_box(w, t, t, mat, 0, i * h / 6, depth));
    }
    for (final double x in <double>[-w / 2, w / 2]) {
      for (int i = 1; i <= 3; i++) {
        net.add(_box(t, h, t, mat, x, h / 2, i * depth / 4));
      }
      for (int i = 1; i <= 5; i++) {
        net.add(_box(t, t, depth, mat, x, i * h / 6, depth / 2));
      }
    }
    for (int i = 0; i <= 12; i++) {
      net.add(_box(t, t, depth, mat, -w / 2 + i * w / 12, h, depth / 2));
    }
    for (int i = 1; i <= 3; i++) {
      net.add(_box(w, t, t, mat, 0, h, i * depth / 4));
    }
    scene.add(net);
    return net;
  }

  /// The simple stepped stands used only when the stadium model cannot load.
  static void addFallbackStands(Scene scene) {
    final PhysicallyBasedMaterial concrete = _flat(0.30, 0.32, 0.36);
    final List<InstancedMesh> crowd = <InstancedMesh>[
      for (final PhysicallyBasedMaterial m in <PhysicallyBasedMaterial>[
        _flat(0.62, 0.12, 0.14),
        _flat(0.70, 0.70, 0.72),
        _flat(0.14, 0.22, 0.52),
        _flat(0.68, 0.54, 0.12),
        _flat(0.10, 0.10, 0.13),
      ])
        InstancedMesh(geometry: CuboidGeometry(vm.Vector3(0.36, 0.5, 0.26)), material: m),
    ];
    final InstancedMesh heads = InstancedMesh(
      geometry: SphereGeometry(radius: 0.13, segments: 8, rings: 5),
      material: _flat(0.55, 0.38, 0.28),
    );
    final math.Random rng = math.Random(7);
    const double first = Tuning.groundBehindGoal + 1;
    for (int tier = 0; tier < 5; tier++) {
      final double z = first + tier * 1.6;
      final double y = tier * 1.1;
      scene.add(_box(_standHalfWidth * 2, 1.1 * (tier + 1), 1.6, concrete, 0, 0.55 * (tier + 1), z));
      for (double x = -_standHalfWidth + 1; x <= _standHalfWidth - 1; x += 0.55) {
        crowd[rng.nextInt(crowd.length)].addInstance(
          vm.Matrix4.translation(vm.Vector3(x + rng.nextDouble() * 0.1, y + 1.35, z + 0.1)),
        );
        heads.addInstance(vm.Matrix4.translation(vm.Vector3(x, y + 1.72, z + 0.1)));
      }
    }
    scene.add(Node()..addComponent(InstancedMeshComponent(heads)));
    for (final InstancedMesh m in crowd) {
      scene.add(Node()..addComponent(InstancedMeshComponent(m)));
    }
  }

  static void _boards(Scene scene) {
    final PhysicallyBasedMaterial boardA = _flat(0.10, 0.20, 0.55, 0.5);
    final PhysicallyBasedMaterial boardB = _flat(0.92, 0.92, 0.92, 0.5);
    for (int i = 0; i < 16; i++) {
      scene.add(_box(4.4, 0.9, 0.12, i.isEven ? boardA : boardB, -33.75 + i * 4.5, 0.45, Tuning.groundBehindGoal - 0.5));
    }
  }
}
