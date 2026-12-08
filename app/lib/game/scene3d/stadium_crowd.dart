import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The people in the stand behind the goal.
///
/// Spectators sit on the raked seating plane of the stadium model, in bands of
/// rows. Each band is one pair of instanced meshes (bodies, heads) under one
/// node, so the crowd costs a handful of draw calls and moves by moving the
/// band nodes: a slow sway while the match is on, and a jump when a goal goes
/// in. Each band also carries a third instanced mesh of raised arms that is
/// shown, waving, only while the crowd is cheering. A slow device gets a thin
/// crowd (every other seat empty) instead.
final class StadiumCrowd {
  StadiumCrowd._(this._bands, this._scene);

  /// Seating plane of the goal-end stand, in the scene's units (metres): height
  /// above the pitch is [_slope] times the distance behind the goal line past
  /// [_planeStart].
  static const double _planeStart = 4.4;
  static const double _slope = 0.4795;
  static const double _firstRow = 5.7;
  static const double _lastRow = 34.2;
  static const double _rowStep = 0.95;
  static const double _halfWidth = 39;
  static const double _seatStep = 0.72;
  static const int _bandCount = 7;

  static const List<List<double>> _shirts = <List<double>>[
    <double>[0.78, 0.12, 0.16],
    <double>[0.92, 0.92, 0.92],
    <double>[0.14, 0.26, 0.66],
    <double>[0.90, 0.72, 0.14],
    <double>[0.12, 0.12, 0.15],
    <double>[0.12, 0.50, 0.26],
    <double>[0.92, 0.46, 0.12],
    <double>[0.50, 0.50, 0.56],
  ];
  static const List<List<double>> _skins = <List<double>>[
    <double>[0.93, 0.74, 0.60],
    <double>[0.80, 0.58, 0.42],
    <double>[0.62, 0.42, 0.30],
    <double>[0.42, 0.28, 0.20],
    <double>[0.26, 0.17, 0.13],
  ];

  final List<_Band> _bands;
  final Scene _scene;

  static StadiumCrowd build(Scene scene, {int seed = 11, bool thin = false}) {
    final math.Random rng = math.Random(seed);
    final List<_Band> bands = <_Band>[];
    final int rows = ((_lastRow - _firstRow) / _rowStep).floor() + 1;
    final int perBand = (rows / _bandCount).ceil();
    for (int b = 0; b < _bandCount; b++) {
      final InstancedMesh bodies = InstancedMesh(
        geometry: CuboidGeometry(vm.Vector3(0.44, 0.56, 0.30)),
        material: _material(),
      );
      final InstancedMesh heads = InstancedMesh(
        geometry: CuboidGeometry(vm.Vector3(0.21, 0.23, 0.21)),
        material: _material(),
      );
      final InstancedMesh arms = InstancedMesh(
        geometry: CuboidGeometry(vm.Vector3(0.09, 0.40, 0.09)),
        material: _material(),
      );
      for (int r = b * perBand; r < math.min((b + 1) * perBand, rows); r++) {
        final double depth = _firstRow + r * _rowStep;
        // A walkway between the two tiers stays empty.
        if (depth > 19.6 && depth < 21.4) {
          continue;
        }
        final double height = _slope * (depth - _planeStart);
        final double rowOffset = (r.isOdd ? 0.5 : 0) * _seatStep;
        int column = 0;
        for (double x = -_halfWidth + rowOffset; x <= _halfWidth; x += _seatStep) {
          column++;
          // Aisles between blocks of seats, and some empty seats.
          final bool empty = column % 13 == 0 || rng.nextDouble() > 0.86;
          if (empty || (thin && (column + r).isOdd)) {
            continue;
          }
          final List<double> shirt = _shirts[rng.nextInt(_shirts.length)];
          final List<double> skin = _skins[rng.nextInt(_skins.length)];
          final double jx = x + (rng.nextDouble() - 0.5) * 0.12;
          final double jz = depth + (rng.nextDouble() - 0.5) * 0.12;
          final double lean = (rng.nextDouble() - 0.5) * 0.10;
          bodies.addInstance(
            vm.Matrix4.translation(vm.Vector3(jx, height + 0.38, jz))..rotateY(lean),
            color: vm.Vector4(shirt[0], shirt[1], shirt[2], 1),
          );
          heads.addInstance(
            vm.Matrix4.translation(vm.Vector3(jx, height + 0.80, jz))..rotateY(lean),
            color: vm.Vector4(skin[0], skin[1], skin[2], 1),
          );
          // Both arms straight up from the shoulders, a little apart.
          for (final double side in const <double>[-1, 1]) {
            arms.addInstance(
              vm.Matrix4.translation(vm.Vector3(jx + side * 0.27, height + 0.86, jz))
                ..rotateY(lean)
                ..rotateZ(side * 0.18),
              color: vm.Vector4(skin[0], skin[1], skin[2], 1),
            );
          }
        }
      }
      final Node node = Node()
        ..castsShadows = false
        ..addComponent(InstancedMeshComponent(bodies))
        ..addComponent(InstancedMeshComponent(heads));
      final Node armsNode = Node()
        ..castsShadows = false
        ..visible = false
        ..addComponent(InstancedMeshComponent(arms));
      node.add(armsNode);
      scene.add(node);
      bands.add(_Band(node, armsNode, rng.nextDouble() * math.pi * 2));
    }
    return StadiumCrowd._(bands, scene);
  }

  static PhysicallyBasedMaterial _material() {
    return PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(1, 1, 1, 1)
      ..roughnessFactor = 0.95
      ..metallicFactor = 0;
  }

  /// Moves the crowd. [clock] is the scene's idle clock (0 under Reduce
  /// Motion, which leaves the crowd still); [energy] is 1 at a goal, fading to 0.
  void animate(double clock, double energy) {
    for (int i = 0; i < _bands.length; i++) {
      final _Band band = _bands[i];
      final double sway = 0.012 * math.sin(clock * 1.7 + band.phase);
      final double jump = energy <= 0
          ? 0
          : 0.34 * energy * math.sin(clock * 9.5 + band.phase).abs();
      band.node.position = vm.Vector3(0, sway + jump, 0);
      // Arms go up while the crowd cheers and wave from band to band.
      band.arms.visible = energy > 0.05 && math.sin(clock * 6.2 + band.phase * 1.7) > -0.55;
    }
  }

  /// Takes the crowd out of the scene.
  void dispose() {
    for (final _Band band in _bands) {
      _scene.remove(band.node);
    }
    _bands.clear();
  }
}

final class _Band {
  _Band(this.node, this.arms, this.phase);

  final Node node;
  final Node arms;
  final double phase;
}
