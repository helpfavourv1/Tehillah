import 'package:tehillah/game/scene3d/figure_rig.dart';
import 'package:tehillah/probe/play_probe_main.dart' as probe;

/// CI probe, never shipped: the same run with figures built as copies of one
/// model, to compare against the normal way.
Future<void> main() async {
  FigureRig.debugShare = true;
  await probe.main();
}
