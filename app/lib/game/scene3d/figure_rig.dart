import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/scene3d/clip_table.dart';

/// One time and weight for a clip in a [FigureRig.pose] call.
typedef ClipMix = ({double time, double weight});

/// A rigged figure whose animation is driven by the caller instead of free
/// running: each frame the scene says which clips show, at what time and with
/// what weight, so a kick lines up with the match's own timeline exactly.
final class FigureRig {
  FigureRig._(this.node, this._clips);

  final Node node;
  final Map<String, AnimationClip> _clips;

  static Future<FigureRig> load(String asset) async {
    final Node node = await Node.fromGlbAsset(asset, maxTextureSize: 1024);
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
        ..seek(m.time + ClipTable.clockOffset);
    }
  }
}
