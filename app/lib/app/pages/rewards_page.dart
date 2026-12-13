import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/ad_provider.dart' show AdState;
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/rewards_screen.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// The list of rewards and whether an ad is ready right now.
class RewardsPage extends StatelessWidget {
  const RewardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.ads,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final AdState ads = s.ads.value;
        return RewardsScreen(
          labels: labels.rewards(),
          entries: labels.rewardEntries(),
          status: ads.rewardedReady
              ? RewardStatus.ready
              : ads.initialized
                  ? RewardStatus.loading
                  : RewardStatus.off,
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
