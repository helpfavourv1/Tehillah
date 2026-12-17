import 'dart:async';

import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/scene3d/scene_gpu.dart';

/// One time and weight for a clip in a [FigureRig.pose] call.
typedef ClipMix = ({double time, double weight});

/// A rigged figure whose animation is driven by the caller instead of free
/// running: each frame the scene says which clips show, at what time and with
/// what weight, so a kick lines up with the match's own timeline exactly.
final class FigureRig {
  FigureRig._(this.node, this._clips);

  final Node node;
  final Map<String, AnimationClip> _clips;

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
      definition: material.definition,
      baseColorTexture: material.baseColorTexture,
      normalTexture: material.normalTexture,
    )
      ..baseColorFactor = material.baseColorFactor.clone()
      ..metallicFactor = material.metallicFactor
      ..roughnessFactor = material.roughnessFactor
      ..normalScale = material.normalScale
      ..doubleSided = material.doubleSided;
  }

  static Future<FigureRig> load(String asset) async {
    final Node node = _copyOf(await template(asset));
    final Map<String, AnimationClip> clips = <String, AnimationClip>{};
    for (final Animation animation in node.parsedAnimations) {
      clips[animation.name] = node.createAnimationClip(animation)
        ..loop = false
        ..playing = false
        ..weight = 0;
    }
    return FigureRig._(node, clips);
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
      entry.value
        ..weight = m.weight
        ..seek(m.time);
    }
  }
}
