import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_scene/scene.dart';
import 'package:tehillah/core/models/match_side.dart';
import 'package:tehillah/core/models/shot_outcome.dart';
import 'package:tehillah/game/geometry/keeper_motion.dart';
import 'package:tehillah/game/geometry/kick_timeline.dart';
import 'package:tehillah/game/geometry/shot_trajectory.dart';
import 'package:tehillah/game/match_world.dart';
import 'package:tehillah/game/scene3d/clip_table.dart';
import 'package:tehillah/game/scene3d/figure_rig.dart';
import 'package:tehillah/game/scene3d/kit_library.dart';
import 'package:tehillah/game/scene3d/pitch_builder.dart';
import 'package:tehillah/game/scene3d/scene_gpu.dart';
import 'package:tehillah/game/scene3d/scene_space.dart';
import 'package:tehillah/game/scene3d/sling_scene.dart';
import 'package:tehillah/game/scene3d/stage_scene.dart';
import 'package:tehillah/game/scene3d/stadium_crowd.dart';
import 'package:tehillah/game/tuning.dart';
import 'package:vector_math/vector_math.dart' as vm;

/// The 3D picture of a [MatchWorld]: builds the scene once and, every frame,
/// poses the shooter, keeper, ball and net from what the world says is
/// happening. It decides nothing about the match.
final class MatchScene implements StageScene {
  MatchScene(this.world);

  /// One file per role, each holding only the clips that role plays (cut from
  /// tools/source/figure.glb by tools/strip_clips.py, clip data unchanged).
  static const String shooterAsset = 'assets/models/figure_shooter.glb';
  static const String keeperAsset = 'assets/models/figure_keeper.glb';
  static const String ballAsset = 'assets/models/ball.png';
  static const String stadiumAsset = 'assets/models/stadium.glb';

  /// The loaded scene kept between matches: loading the stadium and both
  /// figures is the slow part, so every match after the first reuses it and
  /// only changes the world it draws and the opponent's shirt.
  static MatchScene? _kept;

  /// A scene for [world]: the kept one, re-pointed, when it is fully loaded,
  /// otherwise a fresh one that becomes the kept one once it has loaded.
  static MatchScene obtain(MatchWorld world) {
    // Only one kept pitch at a time: two stadiums would be too much on a small phone.
    SlingScene.releaseKept();
    final MatchScene? kept = _kept;
    if (kept != null && kept._ready) {
      kept.world = world;
      return kept;
    }
    return MatchScene(world);
  }

  /// Frees the kept scene (low memory). The next match loads it again.
  static void releaseKept() {
    final MatchScene? kept = _kept;
    _kept = null;
    kept?.scene.dispose();
  }

  MatchWorld world;
  @override
  final Scene scene = Scene();

  late final PitchParts _parts;
  StadiumCrowd? _crowd;
  late final FigureRig _shooter;
  late final FigureRig _keeper;
  late KitLibrary _kits;
  bool _ready = false;
  MatchSide? _dressedFor;

  bool get isReady => _ready;

  /// Builds everything. Throws if the device cannot do 3D or an asset is
  /// missing; the caller then falls back to the flat rig.
  @override
  Future<void> load() async {
    if (_ready) {
      // Reused for a new match: only the opponent's shirt changes.
      _kits = await KitLibrary.load(seed: world.appearanceSeed);
      _dressedFor = null;
      sync();
      return;
    }
    debugPrint('SPIKE load: static resources');
    await SceneGpu.ensure();
    debugPrint('SPIKE load: pitch');
    _parts = PitchBuilder.build(scene);
    try {
      debugPrint('SPIKE load: stadium');
      scene.add(await Node.fromGlbAsset(stadiumAsset, maxTextureSize: 2048));
      _crowd = StadiumCrowd.build(scene, seed: 11);
    } on Object catch (error) {
      debugPrint('MatchScene: stadium model unavailable ($error); using simple stands');
      PitchBuilder.addFallbackStands(scene);
    }
    debugPrint('SPIKE load: kits');
    _kits = await KitLibrary.load(seed: world.appearanceSeed);
    try {
      PitchBuilder.texturize(_parts.ball, await KitLibrary.decodeAsset(ballAsset));
    } on Object catch (error) {
      debugPrint('MatchScene: ball texture unavailable ($error)');
    }
    debugPrint('SPIKE load: shooter');
    _shooter = await FigureRig.load(shooterAsset);
    debugPrint('SPIKE load: keeper');
    _keeper = await FigureRig.load(keeperAsset);
    debugPrint('SPIKE load: done');
    scene
      ..add(_shooter.node)
      ..add(_keeper.node);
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

  @override
  void sync() {
    if (!_ready) {
      return;
    }
    _dress();
    _poseShooter();
    _poseKeeper();
    _poseBall();
    _poseNet();
    _crowd?.animate(world.clock, world.crowdEnergy);
  }

  void _dress() {
    final MatchSide side = world.shooterSide;
    if (side == _dressedFor) {
      return;
    }
    _dressedFor = side;
    final bool home = side == MatchSide.player;
    _kits
      ..dress(_shooter.node, home ? KitId.homeOutfield : KitId.awayOutfield)
      ..dress(_keeper.node, home ? KitId.awayKeeper : KitId.homeKeeper);
  }

  // ---- Shooter -------------------------------------------------------------

  /// Test hook: shows these clips at these times, whatever the match is doing.
  static ({String shooter, double shooterTime, String keeper, double keeperTime})? debugHold;

  void _poseShooter() {
    final KickScript? s = world.script;
    final ({double x, double z}) foot = (x: ClipTable.kickFoot.x, z: ClipTable.kickFoot.z);
    // The kick clip carries the figure from behind the ball onto it, so the
    // node simply stands where the clip ends up with the boot on the ball.
    // The scene mirrors the clip's x axis (measured on the emulator, 12-30),
    // so the clip's x is subtracted, not added.
    final vm.Vector3 origin = vm.Vector3(
      foot.x,
      0,
      SceneSpace.z(Tuning.spotDistance) - foot.z,
    );
    _shooter.node
      ..position = origin
      ..rotation = vm.Quaternion.identity();
    final hold = debugHold;
    if (hold != null) {
      _shooter.pose(<String, ClipMix>{hold.shooter: (time: hold.shooterTime, weight: 1)});
      return;
    }
    if (s == null) {
      // Waiting for the whistle: the first frame of the victory clip, feet
      // planted and arms down (the idle clip is a boxer's guard).
      _shooter.pose(<String, ClipMix>{'victory': (time: 0, weight: 1)});
      return;
    }
    final KickTimeline t = s.timeline;
    final double e = world.elapsed;
    final double kickTime = _kickClipTime(e, t);
    if (e < t.contactAt) {
      _shooter.pose(<String, ClipMix>{
        'penalty_kick': (time: kickTime, weight: 1),
      });
      return;
    }
    final double held = _kickClipTime(t.contactAt, t);
    final double since = t.sinceContact(e);
    final double blend = (since / 0.25).clamp(0.0, 1.0).toDouble();
    final String mood = s.result == ShotResult.goal ? 'victory' : 'defeat';
    final ({double x, double z}) hips = _kickHipsAt(held);
    _shooter.node.position = origin +
        vm.Vector3(
          -(hips.x - ClipTable.restHips.x) * blend,
          0,
          (hips.z - ClipTable.restHips.z) * blend,
        );
    _shooter.pose(<String, ClipMix>{
      'penalty_kick': (time: held, weight: 1 - blend),
      mood: (time: math.min(since, ClipTable.duration[mood] ?? since), weight: blend),
    });
  }

  /// Seconds into the kick clip at [e] seconds into the kick: the run-up is
  /// stretched so the boot reaches the ball exactly when the strike ends.
  double _kickClipTime(double e, KickTimeline t) {
    final double end = ClipTable.duration['penalty_kick'] ?? ClipTable.kickContact;
    final double raw = e < t.flightStart
        ? e * (ClipTable.kickContact / t.flightStart)
        : ClipTable.kickContact + (e - t.flightStart);
    return math.min(raw, end);
  }

  ({double x, double z}) _kickHipsAt(double clipTime) {
    final List<({double t, double x, double z})> h = ClipTable.kickHips;
    for (int i = 1; i < h.length; i++) {
      if (clipTime <= h[i].t) {
        final double u = (clipTime - h[i - 1].t) / (h[i].t - h[i - 1].t);
        return (
          x: h[i - 1].x + (h[i].x - h[i - 1].x) * u,
          z: h[i - 1].z + (h[i].z - h[i - 1].z) * u,
        );
      }
    }
    return (x: h.last.x, z: h.last.z);
  }

  // ---- Keeper --------------------------------------------------------------

  void _poseKeeper() {
    final hold = debugHold;
    if (hold != null) {
      _keeper.pose(<String, ClipMix>{hold.keeper: (time: hold.keeperTime, weight: 1)});
      return;
    }
    final vm.Vector3 base = vm.Vector3(0, 0, SceneSpace.z(Tuning.keeperZ));
    final KickScript? s = world.script;
    final double idleTime = _loop(world.clock, 'gk_idle');
    _keeper.node
      ..position = base
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(0, 1, 0), math.pi)
      ..scale = vm.Vector3(1, 1, 1);
    if (s == null) {
      _keeper.pose(<String, ClipMix>{'gk_idle': (time: idleTime, weight: 1)});
      return;
    }
    final KickTimeline t = s.timeline;
    final double ks = t.keeperSeconds(world.elapsed);
    if (ks <= 0) {
      _keeper.pose(<String, ClipMix>{'gk_idle': (time: idleTime, weight: 1)});
      return;
    }
    final GoalPoint aim = s.result == ShotResult.saved
        ? s.target
        : KeeperMotion.diveTarget(s.record.outcome.keeperDive);
    final bool wide = aim.x.abs() >= 0.9;
    final bool high = aim.y >= 1.2;
    final String clip = wide ? (high ? 'gk_dive' : 'gk_block') : (high ? 'gk_miss' : 'gk_catch');
    final ClipReach reach = ClipTable.keeperReach[clip]!;
    // Hurry the clip so the gloves arrive as the ball does.
    final double arrive = math.max(t.flightSeconds * 0.92, 0.3);
    final double rate = (reach.time / arrive).clamp(0.8, 2.6).toDouble();
    final double clipTime = math.min(ks * rate, ClipTable.duration[clip] ?? ks * rate);
    final double u = (clipTime / reach.time).clamp(0.0, 1.0).toDouble();
    final double ease = u * u * (3 - 2 * u);
    // The clips dive toward the figure's -X; the keeper faces the camera, so
    // an unmirrored dive goes camera-right and a mirrored one camera-left.
    final bool mirror = wide && aim.x < 0;
    final double reachX = wide ? (mirror ? -reach.handX.abs() : reach.handX.abs()) : 0;
    final double dx = wide ? aim.x - reachX : aim.x;
    final double dy = clip == 'gk_catch' ? 0 : (aim.y - reach.handY).clamp(-0.3, 0.5).toDouble();
    _keeper.node
      ..position = base + vm.Vector3(dx * ease, dy * ease, 0)
      ..scale = vm.Vector3(mirror ? -1 : 1, 1, 1);
    final double blend = (ks / 0.12).clamp(0.0, 1.0).toDouble();
    _keeper.pose(<String, ClipMix>{
      'gk_idle': (time: idleTime, weight: 1 - blend),
      clip: (time: clipTime, weight: blend),
    });
  }

  // ---- Ball and net --------------------------------------------------------

  void _poseBall() {
    final WorldPoint p = world.ballPosition;
    _parts.ball
      ..position = vm.Vector3(p.x, p.y, SceneSpace.z(p.z))
      ..rotation = vm.Quaternion.axisAngle(vm.Vector3(1, 0, 0), world.ballSpin);
  }

  void _poseNet() {
    final double ripple = world.netRipple;
    final double wobble = ripple * 0.22 * math.sin(world.sinceContact * 38);
    _parts.net.position = vm.Vector3(0, 0, wobble);
  }

  double _loop(double seconds, String clip) {
    final double length = ClipTable.duration[clip] ?? 1;
    return seconds % length;
  }
}
