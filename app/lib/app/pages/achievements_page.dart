import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/catalog/achievement_catalog.dart';
import 'package:tehillah/core/logic/achievements_engine.dart';
import 'package:tehillah/core/models/achievement_def.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/achievements_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// The nine fruit of the Spirit, with progress toward each.
class AchievementsPage extends StatelessWidget {
  const AchievementsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.progress, s.achievements]),
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        return AchievementsScreen(
          labels: labels.achievements(),
          entries: <AchievementEntry>[
            for (final AchievementDef def in AchievementCatalog.all)
              AchievementEntry(
                id: def.id,
                name: labels.achievementName(def),
                description: labels.achievementDescription(def),
                value: AchievementsEngine.valueOf(def.rule, s.progress.progress),
                threshold: def.threshold,
                unlocked: s.achievements.value.unlocked.contains(def.id),
              ),
          ],
          onBack: () => Navigator.of(context).pop(),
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
