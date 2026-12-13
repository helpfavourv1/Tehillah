import 'package:flutter/widgets.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/theme/tokens.dart';
import 'package:tehillah/widgets/app_card.dart';
import 'package:tehillah/widgets/app_chip.dart';
import 'package:tehillah/widgets/nav_bar.dart';
import 'package:tehillah/widgets/screen_frame.dart';

/// Whether a rewarded ad can be shown right now.
enum RewardStatus { ready, loading, off }

final class RewardsLabels {
  const RewardsLabels({
    required this.title,
    required this.back,
    required this.intro,
    required this.ready,
    required this.loading,
    required this.off,
  });

  final String title;
  final String back;

  /// One line saying watching is always optional.
  final String intro;
  final String ready;
  final String loading;
  final String off;
}

/// One reward a rewarded ad can buy.
final class RewardEntry {
  const RewardEntry({required this.id, required this.icon, required this.title, required this.body});

  final String id;
  final IconData icon;
  final String title;
  final String body;
}

/// Every reward in one place: what it gives and whether an ad is ready now.
/// The rewards themselves appear where they help (kickoff, pause, after a
/// defeat, Sling and Stone, Daily Bread); this page only explains them.
class RewardsScreen extends StatelessWidget {
  const RewardsScreen({
    required this.labels,
    required this.entries,
    required this.status,
    required this.onBack,
    super.key,
    this.bottom,
  });

  final RewardsLabels labels;
  final List<RewardEntry> entries;
  final RewardStatus status;
  final VoidCallback onBack;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final AppThemeData theme = AppTheme.of(context);
    final AppPalette p = theme.palette;
    final (String, ChipTone, IconData) chip = switch (status) {
      RewardStatus.ready => (labels.ready, ChipTone.success, AppIcons.check),
      RewardStatus.loading => (labels.loading, ChipTone.neutral, AppIcons.timer),
      RewardStatus.off => (labels.off, ChipTone.warning, AppIcons.offline),
    };
    return ScreenFrame(
      navBar: NavBar.back(onBack: onBack, backLabel: labels.back, title: labels.title),
      bottom: bottom,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(Sp.md, Sp.sm, Sp.md, Sp.lg),
        children: <Widget>[
          Text(labels.intro, style: theme.text.callout.copyWith(color: p.textSecondary)),
          const SizedBox(height: Sp.md),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: AppChip(label: chip.$1, icon: chip.$3, tone: chip.$2),
          ),
          for (final RewardEntry e in entries) ...<Widget>[
            const SizedBox(height: Sp.md),
            AppCard(key: ValueKey<String>(e.id), label: e.title, subtitle: e.body, leading: e.icon),
          ],
        ],
      ),
    );
  }
}
