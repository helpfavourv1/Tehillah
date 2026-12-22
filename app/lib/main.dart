import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tehillah/app/app.dart';
import 'package:tehillah/app/boot.dart';
import 'package:tehillah/app/boot_failure.dart';
import 'package:tehillah/game/scene3d/figure_rig.dart';
import 'package:tehillah/game/scene3d/match_scene.dart';
import 'package:tehillah/game/scene3d/scene_gpu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await initializeDateFormatting();
    final Boot started = await boot();
    runApp(TehillahApp(services: started.services, errors: started.errors));
    // The 3D engine's one-time set-up runs while the player is still on the
    // home screen, so the first match does not pay for it.
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 1500), () async {
        try {
          await SceneGpu.ensure();
          FigureRig.preload(MatchScene.figureAsset);
        } on Object catch (_) {
          // The stage reports 3D as unavailable when a match needs it.
        }
      }),
    );
  } on Object catch (error, stack) {
    runApp(BootFailureApp(error: error, stack: stack));
  }
}
