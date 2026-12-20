import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/scene3d/clip_table.dart';
import 'package:tehillah/game/scene3d/scene_gpu.dart';

/// One time and weight for a clip in a [FigureRig.pose] call.
typedef ClipMix = ({double time, double weight});

/// A rigged figure whose animation is driven by the caller instead of free
/// running: each frame the scene says which clips show, at what time and with
/// what weight, so a kick lines up with the match's own timeline exactly.
final class FigureRig {
  FigureRig._(this.node);

  final Node node;
  final Map<String, AnimationClip> _clips = <String, AnimationClip>{};
  bool _disposed = false;

  /// The same figure without any animation: it unpacks in a fraction of a
  /// second, so the pitch never waits for the long animation to arrive.
  static const String meshAsset = 'assets/models/figure_mesh.glb';

  /// Where each clip starts inside the model's one long animation, in seconds.
  /// Printed by tools/slim_figure.py; the engine unpacks one animation far
  /// faster than ten.
  static const Map<String, double> clipStart = <String, double>{
    'defeat': 0.0,
    'gk_block': 4.0,
    'gk_catch': 7.5,
    'gk_dive': 10.633,
    'gk_idle': 14.9,
    'gk_miss': 20.567,
    'idle_a': 24.533,
    'penalty_kick': 29.2,
    'sling_pitch': 31.733,
    'victory': 35.233,
  };

  /// The clips run one frame past their listed length.
  static const double _clipSlack = 0.033;

  static final Map<String, Future<Node>> _templates = <String, Future<Node>>{};

  /// Reads and unpacks the model once per run. The unpacking is slow but runs
  /// mostly off the main thread, so it is started while the player is still on
  /// the home screen and every figure after that is a copy of the result.
  static Future<Node> template(String asset) => _templates[asset] ??= _build(asset);

  static Future<Node> _build(String asset) async {
    try {
      await SceneGpu.ensure();
      return await Node.fromGlbAsset(asset, maxTextureSize: 1024);
    } on Object {
      _templates.remove(asset);
      rethrow;
    }
  }

  /// Starts [template] in the background; failures are left for the stage to
  /// meet when it needs the figure.
  static void preload(String asset) {
    unawaited(template(meshAsset).then((Node _) {}, onError: (Object _) {}));
    unawaited(template(asset).then((Node _) {}, onError: (Object _) {}));
  }

  /// A figure of its own: copies share the model's meshes but not its
  /// material, so each can wear a different kit.
  static Node _copyOf(Node template) {
    final Node node = template.clone();
    final Map<Material, Material> own = Map<Material, Material>.identity();
    void walk(Node n) {
      final Mesh? mesh = n.mesh;
      if (mesh != null) {
        for (final MeshPrimitive primitive in mesh.primitives) {
          final Material shared = primitive.material;
          primitive.material = own[shared] ??= _ownMaterial(shared);
        }
      }
      n.children.forEach(walk);
    }

    walk(node);
    return node;
  }

  static Material _ownMaterial(Material material) {
    if (material is! PhysicallyBasedMaterial) {
      return material;
    }
    return PhysicallyBasedMaterial(
      baseColorTexture: material.baseColorTexture,
      normalTexture: material.normalTexture,
    )
      ..baseColorFactor = material.baseColorFactor.clone()
      ..metallicFactor = material.metallicFactor
      ..roughnessFactor = material.roughnessFactor
      ..normalScale = material.normalScale
      ..doubleSided = material.doubleSided;
  }

  /// The figure comes back at once, standing hidden; [animated] completes when
  /// its animation has been unpacked and attached, true if it worked. A scene
  /// must wait for it before the match starts: the match clock drives the
  /// poses, so a figure that gets its animation late would kick after the ball
  /// has already gone.
  static Future<FigureRig> load(String asset) async {
    final FigureRig rig = FigureRig._(_copyOf(await template(meshAsset)));
    rig.node.visible = false;
    rig.animated = rig._attach(asset);
    return rig;
  }

  /// Completes true once every clip is attached and the figure is shown.
  late final Future<bool> animated;

  /// Set only by CI probes, to hold the animation back like a slow phone does.
  @visibleForTesting
  static Duration debugAnimationDelay = Duration.zero;

  Future<bool> _attach(String asset) async {
    try {
      if (debugAnimationDelay > Duration.zero) {
        await Future<void>.delayed(debugAnimationDelay);
      }
      final Stopwatch watch = Stopwatch()..start();
      final Node source = await template(asset);
      if (_disposed) {
        return false;
      }
      final Animation all = source.parsedAnimations.firstWhere((Animation a) => a.name == 'all');
      for (final String name in clipStart.keys) {
        _clips[name] = node.createAnimationClip(all)
          ..loop = false
          ..playing = false
          ..weight = 0;
      }
      debugPrint('FigureRig: animation attached after ${watch.elapsedMilliseconds} ms');
      node.visible = true;
      return true;
    } on Object catch (error) {
      debugPrint('FigureRig: animation unavailable ($error)');
      return false;
    }
  }

  /// Stops a late-arriving animation from touching a figure that is gone.
  void dispose() {
    _disposed = true;
  }

  bool has(String name) => _clips.containsKey(name);

  /// Shows exactly the clips in [mix]; every other clip is switched off.
  void pose(Map<String, ClipMix> mix) {
    for (final MapEntry<String, AnimationClip> entry in _clips.entries) {
      final ClipMix? m = mix[entry.key];
      if (m == null || m.weight <= 0) {
        entry.value.weight = 0;
        continue;
      }
      final double length = (ClipTable.duration[entry.key] ?? 0) + _clipSlack;
      entry.value
        ..weight = m.weight
        ..seek(clipStart[entry.key]! + math.min(m.time, length));
    }
  }
}
