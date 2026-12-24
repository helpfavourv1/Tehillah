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

  /// Models unpacked ahead of need, one per figure: a copy made with
  /// [Node.clone] shares the original's skeleton, so only a model unpacked on
  /// its own bends its bones when the clips play.
  static final Map<String, List<Future<Node>>> _spare = <String, List<Future<Node>>>{};

  /// Test hook: build figures as copies of one model (the faulty way).
  @visibleForTesting
  static bool debugShare = false;

  static Future<Node> _build(String asset) async {
    await SceneGpu.ensure();
    return Node.fromGlbAsset(asset, maxTextureSize: 1024);
  }

  /// Starts unpacking the two figures a match needs while the player is still
  /// on the home screen; failures are left for the stage to meet.
  static void preload(String asset) {
    if (_spare.containsKey(asset)) {
      return;
    }
    final List<Future<Node>> list = _spare[asset] = <Future<Node>>[_build(asset)];
    // The second starts when the first is done, so the two do not fight over
    // the device's threads.
    list.add(list.first.then((Node _) => _build(asset)));
    for (final Future<Node> f in list) {
      unawaited(f.then((Node _) {}, onError: (Object _) {}));
    }
  }

  static Future<Node> _take(String asset) {
    final List<Future<Node>>? list = _spare[asset];
    if (list != null && list.isNotEmpty) {
      final Future<Node> f = list.removeAt(0);
      return f.catchError((Object _) => _build(asset));
    }
    return _build(asset);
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

  static Node _ownMaterials(Node node) {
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

  /// A figure of its own, animation attached before it is returned: the match
  /// clock drives the poses, so a figure must never be shown without its clips.
  static Future<FigureRig> load(String asset) async {
    final Node source = await _take(asset);
    final FigureRig rig = FigureRig._(debugShare ? _copyOf(source) : _ownMaterials(source));
    final Animation all = source.parsedAnimations.firstWhere((Animation a) => a.name == 'all');
    for (final String name in clipStart.keys) {
      rig._clips[name] = rig.node.createAnimationClip(all)
        ..loop = false
        ..playing = false
        ..weight = 0;
    }
    return rig;
  }

  /// Marks the figure as gone.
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
