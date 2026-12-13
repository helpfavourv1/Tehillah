import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/app/start_play.dart';
import 'package:tehillah/app/update_prompt.dart';
import 'package:tehillah/core/catalog/achievement_catalog.dart';
import 'package:tehillah/core/catalog/ball_catalog.dart';
import 'package:tehillah/core/catalog/gear_catalog.dart';
import 'package:tehillah/core/catalog/stage_catalog.dart';
import 'package:tehillah/core/logic/progression_rules.dart';
import 'package:tehillah/core/models/ball_def.dart';
import 'package:tehillah/core/models/gear_def.dart';
import 'package:tehillah/core/models/loadout.dart';
import 'package:tehillah/core/models/progress.dart';
import 'package:tehillah/core/models/stage_def.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/home_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// Home, wired to progress, achievements, the daily challenge and the ad slot.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  AppServices? _services;
  bool _promptHandled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_services == null) {
      final AppServices s = AppScope.of(context);
      _services = s;
      s.flags.addListener(_checkUpdate);
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpdate());
    }
  }

  @override
  void dispose() {
    _services?.flags.removeListener(_checkUpdate);
    super.dispose();
  }

  /// Flags arrive after the first frame, so this runs on every change until
  /// the prompt has been shown once.
  void _checkUpdate() {
    final AppServices? s = _services;
    if (s == null || _promptHandled || !mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) {
      return;
    }
    unawaited(maybePromptUpdate(context, s).then((bool shown) => _promptHandled = shown));
  }

  String _loadoutSummary(AppServices s, Labels labels) {
    final Loadout picked = s.loadout.value.selected;
    final BallDef? ball = BallCatalog.byId(picked.ballId);
    final String? gearId = picked.gearId;
    final GearDef? gear = gearId == null ? null : GearCatalog.byId(gearId);
    final String ballName = ball == null ? '' : labels.ballName(ball);
    final String gearName = gear == null ? labels.l.introNoGear : labels.gearName(gear);
    return '$ballName · $gearName';
  }

  void _open(String route) => unawaited(Navigator.of(context).pushNamed(route));

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.progress, s.achievements, s.daily]),
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final Progress progress = s.progress.progress;
        final StageDef? next = ProgressionRules.nextJourneyMatch(progress)?.stage;
        return HomeScreen(
          labels: labels.home(),
          nextStageName: next == null ? null : labels.stageName(next.nameKey),
          lamps: progress.lamps.length,
          totalStages: StageCatalog.stages.length,
          totalStars: progress.totalStars,
          achievementsUnlocked: s.achievements.value.unlocked.length,
          achievementsTotal: AchievementCatalog.all.length,
          loadoutSummary: _loadoutSummary(s, labels),
          dailyDone: s.daily.value.completed,
          dailyStreak: s.daily.value.streak,
          onPlay: () => startPlay(context, PlayFlow.continueArgs(progress)),
          onJourney: () => _open(AppRoutes.journey),
          onModes: () => _open(AppRoutes.modes),
          onDaily: () => _open(AppRoutes.daily),
          onVerses: () => _open(AppRoutes.verses),
          onLoadout: () => _open(AppRoutes.loadout),
          onAchievements: () => _open(AppRoutes.achievements),
          onSettings: () => _open(AppRoutes.settings),
          onRewards: () => _open(AppRoutes.rewards),
          bottom: AdSlot(
            state: s.ads,
            onMetrics: (int widthDp, bool keyboardOpen) {
              s.ads.requestBanner(widthDp);
              s.ads.setKeyboardOpen(keyboardOpen);
            },
            bannerBuilder: s.bannerBuilder,
          ),
        );
      },
    );
  }
}
