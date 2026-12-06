import 'package:flutter_scene/scene.dart';
import 'package:tehillah/game/geometry/pitch_projection.dart';
import 'package:tehillah/game/scene3d/scene_space.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The match camera: a level pinhole behind the shooter whose frustum is cut
/// from the very numbers [PitchProjection] uses, so a point the aim layers
/// compute on screen is the point the scene draws there.
final class PitchCamera extends PerspectiveCamera {
  PitchCamera(this.pitch)
      : super(
          position: vm.Vector3(0, Tuning.cameraHeight, SceneSpace.z(Tuning.cameraZ)),
          target: vm.Vector3(0, Tuning.cameraHeight, 0),
          up: vm.Vector3(0, 1, 0),
          fovNear: 0.3,
          fovFar: 400,
        );

  final PitchProjection pitch;

  @override
  CameraProjection get projection {
    final double focal = pitch.k * Tuning.cameraZ;
    return OffAxisProjection(
      tanLeft: -pitch.centerX / focal,
      tanRight: (pitch.width - pitch.centerX) / focal,
      tanUp: pitch.horizon / focal,
      tanDown: (pitch.horizon - pitch.height) / focal,
      near: fovNear,
      far: fovFar,
    );
  }
}
