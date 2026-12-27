import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/game/geometry/shot_trajectory.dart';
import 'package:tehillah/game/scene3d/clip_table.dart';
import 'package:tehillah/game/scene3d/figure_rig.dart';
import 'package:tehillah/game/scene3d/kit_library.dart';
import 'package:tehillah/game/scene3d/match_scene.dart';
import 'package:tehillah/game/scene3d/pitch_builder.dart';
import 'package:tehillah/game/scene3d/scene_gpu.dart';
import 'package:tehillah/game/scene3d/scene_space.dart';
import 'package:tehillah/game/scene3d/stadium_crowd.dart';
import 'package:tehillah/game/scene3d/stage_scene.dart';
import 'package:tehillah/game/sling_world.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:tehillah/theme/tokens.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// One target in the scene: a live disc with rings, or the ring and tick it
/// becomes once struck. The two are told apart by shape, not by colour.
final class _TargetNode {
  _TargetNode(this.root, this.live, this.hit);

  final Node root;
  final Node live;
  final Node hit;
}

/// The 3D picture of a [SlingWorld]: the thrower at the sling, the discs on
/// the goal, and the stone leaving his hand. It decides nothing about the
/// round; the rules have already said what the stone hits.
final class SlingScene implements StageScene {
  SlingScene(this.world, {required this.palette});

  static const String figureAsset = 'assets/models/figure_thrower.glb';
  static const String ballAsset = 'assets/models/ball.png';
  static const String stadiumAsset = 'assets/models/stadium.glb';

  /// How long the thrower winds up before the stone leaves his hand. The
  /// round's clock is told so the stone still lands when the rules decided.
  static const double windupSeconds = 0.4;

  /// How much of the pitch clip is played during the wind-up, in clip seconds.
  static const double _windupClipSpan = 0.6;

  /// How long the thrower takes to settle after the stone has landed.
  static const double _settleSeconds = 0.4;

  /// The thrower stands so his hand at the release is over the spot.
  static final vm.Vector3 _origin = vm.Vector3(
    Tuning.shooterX - ClipTable.slingHand.x,
    0,
    SceneSpace.z(Tuning.spotDistance) - ClipTable.slingHand.z,
  );

  /// The loaded scene kept between rounds, as for the match: only the world
  /// it draws changes. Not reused when the theme palette has changed, because
  /// the discs and backdrop were coloured from it.
  static SlingScene? _kept;

  static SlingScene obtain(SlingWorld world, {required AppPalette palette}) {
    MatchScene.releaseKept();
    final SlingScene? kept = _kept;
    if (kept != null && kept._ready && kept.palette == palette) {
      kept.world = world;
      return kept;
    }
    return SlingScene(world, palette: palette);
  }

  /// Frees the kept scene (low memory). The next round loads it again.
  static void releaseKept() {
    final SlingScene? kept = _kept;
    _kept = null;
    kept?.scene.dispose();
  }

  SlingWorld world;
  final AppPalette palette;

  @override
  final Scene scene = Scene();

  late final PitchParts _parts;
  late final FigureRig _thrower;
  late final KitLibrary _kits;
  late final Node _stone;
  StadiumCrowd? _crowd;
  List<SlingTarget>? _builtFor;
  final List<_TargetNode> _targets = <_TargetNode>[];
  bool _ready = false;
  int _fallenCount = 0;
  double _cheerFrom = -100;
  double _clipAtLanding = 0;
  double _landedAt = -100;
  bool _wasThrowing = false;

  /// Real time, so the thrower and the crowd keep moving after the round's own
  /// clock has stopped at the end of the round.
  final Stopwatch _watch = Stopwatch()..start();

  double get _now => _watch.elapsedMilliseconds / 1000;

  @override
  Future<void> load() async {
    if (_ready) {
      sync();
      return;
    }
    debugPrint('SPIKE load: sling scene built from scratch');
    await SceneGpu.ensure();
    _parts = PitchBuilder.build(scene);
    // The picture's own ball is the stone, drawn by this scene.
    _parts.ball.visible = false;
    try {
      scene.add(await Node.fromGlbAsset(stadiumAsset, maxTextureSize: 2048));
      _crowd = StadiumCrowd.build(scene, seed: 11);
    } on Object catch (error) {
      debugPrint('SlingScene: stadium model unavailable ($error); using simple stands');
      PitchBuilder.addFallbackStands(scene);
    }
    _kits = await KitLibrary.load();
    _addBackdrop();
    _stone = Node(
      mesh: Mesh(
        SphereGeometry(radius: SlingTuning.stoneRadius, segments: 16, rings: 10),
        _flat(const Color(0xFF55504A), 0.9),
      ),
    )..visible = false;
    scene.add(_stone);
    _thrower = await FigureRig.load(figureAsset);
    _kits.dress(_thrower.node, KitId.homeOutfield);
    scene.add(_thrower.node);
    _ready = true;
    _kept = this;
    sync();
  }

  @override
  void reduceDetail() {
    final StadiumCrowd? old = _crowd;
    if (old == null) {
      return;
    }
    old.dispose();
    _crowd = StadiumCrowd.build(scene, seed: 11, thin: true);
  }

  @override
  void dispose() {
    if (identical(_kept, this)) {
      return;
    }
    scene.dispose();
  }

  static PhysicallyBasedMaterial _flat(Color c, double roughness) {
    return PhysicallyBasedMaterial()
      ..baseColorFactor = vm.Vector4(c.r, c.g, c.b, 1)
      ..metallicFactor = 0
      ..roughnessFactor = roughness;
  }

  /// A panel filling the goal mouth, so the discs read clearly against it.
  void _addBackdrop() {
    final double w = Tuning.halfGoal * 2;
    scene.add(
      Node(
        mesh: Mesh(
          CuboidGeometry(vm.Vector3(w, Tuning.goalHeight, 0.04)),
          _flat(palette.bgSecondary, 0.95),
        ),
      )..position = vm.Vector3(0, Tuning.goalHeight / 2, 0.02),
    );
  }

  Node _disc(double radius, Color colour, double depth) {
    return Node(
      mesh: Mesh(
        CylinderGeometry(bottomRadius: 1, topRadius: 1, height: 0.04, radialSegments: 40),
        _flat(colour, 0.9),
      ),
    )
      ..position = vm.Vector3(0, 0, -depth)
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), math.pi / 2)
      ..scale = vm.Vector3(radius, 1, radius);
  }

  Node _bar(double x0, double y0, double x1, double y1, Color colour, double depth) {
    final double dx = x1 - x0;
    final double dy = y1 - y0;
    return Node(
      mesh: Mesh(
        CuboidGeometry(vm.Vector3(math.sqrt(dx * dx + dy * dy) + 0.1, 0.1, 0.04)),
        _flat(colour, 0.9),
      ),
    )
      ..position = vm.Vector3((x0 + x1) / 2, (y0 + y1) / 2, -depth)
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 0, 1), math.atan2(dy, dx));
  }

  void _buildTargets(List<SlingTarget> targets) {
    for (final _TargetNode t in _targets) {
      scene.remove(t.root);
    }
    _targets.clear();
    for (final SlingTarget _ in targets) {
      final Node live = Node()
        ..addAll(<Node>[
          _disc(1, palette.accent, 0.12),
          _disc(0.66, palette.onAccent, 0.16),
          _disc(0.56, palette.accent, 0.20),
          _disc(0.3, palette.onAccent, 0.24),
        ]);
      final Node hit = Node()
        ..addAll(<Node>[
          _disc(1, palette.success, 0.12),
          _disc(0.82, palette.bgSecondary, 0.16),
          _bar(-0.4, 0.02, -0.08, -0.36, palette.success, 0.20),
          _bar(-0.08, -0.36, 0.45, 0.34, palette.success, 0.24),
        ])
        ..visible = false;
      final Node root = Node()..addAll(<Node>[live, hit]);
      scene.add(root);
      _targets.add(_TargetNode(root, live, hit));
    }
    _builtFor = targets;
    _fallenCount = 0;
  }

  @override
  void sync() {
    if (!_ready) {
      return;
    }
    if (!identical(_builtFor, world.targets)) {
      _buildTargets(world.targets);
    }
    _poseTargets();
    _poseThrower();
    _poseStone();
    _crowd?.animate(_now, _crowdEnergy());
  }

  void _poseTargets() {
    final Set<int> fallen = world.fallen;
    for (int i = 0; i < _targets.length && i < world.targets.length; i++) {
      final GoalPoint at = world.targetPoint(i);
      final double r = world.targets[i].radius;
      final bool down = fallen.contains(i);
      _targets[i].root
        ..position = vm.Vector3(at.x, at.y, 0)
        ..scale = vm.Vector3(r * Tuning.halfGoal, r * Tuning.goalHeight, 1);
      _targets[i].live.visible = !down;
      _targets[i].hit.visible = down;
    }
  }

  double _crowdEnergy() {
    final int now = world.fallen.length;
    if (now > _fallenCount) {
      _cheerFrom = _now;
    }
    _fallenCount = now;
    return math.max(1 - (_now - _cheerFrom) / 2.6, 0);
  }

  void _poseThrower() {
    _thrower.node
      ..position = _origin
      ..rotation = vm.Quaternion.identity();
    final double idle = (_now % (ClipTable.duration['idle_a'] ?? 1)).toDouble();
    final StoneFlight? f = world.flight;
    final double end = ClipTable.duration['sling_pitch'] ?? ClipTable.slingRelease;
    if (f != null) {
      _wasThrowing = true;
      final double start = ClipTable.slingRelease - _windupClipSpan;
      final double clip = f.elapsed < f.windup && f.windup > 0
          ? start + (f.elapsed / f.windup) * _windupClipSpan
          : ClipTable.slingRelease + (f.elapsed - f.windup);
      final double t = math.min(clip, end);
      _clipAtLanding = t;
      _landedAt = _now;
      final double blend = (f.elapsed / 0.12).clamp(0.0, 1.0).toDouble();
      _thrower.pose(<String, ClipMix>{
        'idle_a': (time: idle, weight: 1 - blend),
        'sling_pitch': (time: t, weight: blend),
      });
      return;
    }
    if (_wasThrowing) {
      final double since = _now - _landedAt;
      final double blend = (since / _settleSeconds).clamp(0.0, 1.0).toDouble();
      if (blend >= 1) {
        _wasThrowing = false;
      } else {
        _thrower.pose(<String, ClipMix>{
          'idle_a': (time: idle, weight: blend),
          'sling_pitch': (time: _clipAtLanding, weight: 1 - blend),
        });
        return;
      }
    }
    _thrower.pose(<String, ClipMix>{'idle_a': (time: idle, weight: 1)});
  }

  void _poseStone() {
    final StoneFlight? f = world.flight;
    final WorldPoint? p = world.stonePosition;
    if (f == null || p == null || !f.released) {
      _stone.visible = false;
      return;
    }
    final WorldPoint start = ShotTrajectory.flightAt(
      f.shot.copyWith(power: 1, curve: 0),
      f.target,
      0,
    );
    final double left = 1 - f.progress;
    final vm.Vector3 hand = _origin +
        vm.Vector3(ClipTable.slingHand.x, ClipTable.slingHand.y, ClipTable.slingHand.z);
    // Starts in the hand and ends exactly where the rules aimed it.
    _stone
      ..visible = true
      ..position = vm.Vector3(
        p.x + (hand.x - start.x) * left,
        p.y + (hand.y - start.y) * left,
        SceneSpace.z(p.z) + (hand.z - SceneSpace.z(start.z)) * left,
      );
  }
}
