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
    'gk_block': 5.8,
    'gk_catch': 9.3,
    'gk_dive': 12.433,
    'gk_idle': 16.7,
    'gk_miss': 22.367,
    'idle_a': 26.333,
    'penalty_kick': 31.0,
    'sling_pitch': 33.533,
    'victory': 37.033,
  };

  /// The clips run one frame past their listed length.
  static const double _clipSlack = 0.033;

  /// The longest a figure stays hidden while its animation unpacks.
  static const Duration _hiddenFor = Duration(seconds: 6);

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
  /// Only the still figure, which is all the pitch waits for. The animation
  /// unpacks after it, so it never competes with the kits and ball for the
  /// device's threads while the loading screen is up.
  static void preloadMesh() {
    unawaited(template(meshAsset).then((Node _) {}, onError: (Object _) {}));
  }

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

  /// A figure that is on the pitch at once but stays hidden until [asset]'s
  /// animation has been unpacked in the background and attached, so nobody
  /// sees it stiff in its bind pose, for at most [_hiddenFor]. If the animation
  /// cannot load the figure is shown still rather than not at all.
  static Future<FigureRig> load(String asset) async {
    final FigureRig rig = FigureRig._(_copyOf(await template(meshAsset)));
    rig.node.visible = false;
    // A player is never missing for long: if the animation is slow to arrive
    // the figure shows standing still and starts moving when it does.
    Timer(_hiddenFor, () {
      if (!rig._disposed) {
        rig.node.visible = true;
      }
    });
    unawaited(rig._attach(asset));
    return rig;
  }

  Future<void> _attach(String asset) async {
    try {
      final Stopwatch watch = Stopwatch()..start();
      final Node source = await template(asset);
      if (_disposed) {
        return;
      }
      final Animation all = source.parsedAnimations.firstWhere((Animation a) => a.name == 'all');
      for (final String name in clipStart.keys) {
        _clips[name] = node.createAnimationClip(all)
          ..loop = false
          ..playing = false
          ..weight = 0;
      }
      debugPrint('FigureRig: animation attached after ${watch.elapsedMilliseconds} ms');
    } on Object catch (error) {
      debugPrint('FigureRig: animation unavailable ($error); figure stays still');
    }
    if (!_disposed) {
      node.visible = true;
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
