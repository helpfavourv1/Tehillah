import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/theme/app_icon.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/theme/tokens.dart';
import 'package:tehillah/widgets/app_card.dart';
import 'package:tehillah/widgets/app_chip.dart';
import 'package:tehillah/widgets/primary_button.dart';

/// One fact about the match, shown as a chip (boss stage, wind, kick count).
final class KickoffFact {
  const KickoffFact({required this.label, required this.icon, this.tone = ChipTone.neutral});

  final String label;
  final IconData icon;
  final ChipTone tone;
}

final class KickoffLabels {
  const KickoffLabels({required this.tapToStart, required this.preparing});

  /// The hint under the card, for example "Tap to kick off".
  final String tapToStart;

  /// The hint shown instead while the pitch is still being prepared.
  final String preparing;
}

/// The line-up card laid over the pitch before the first kick: which stage and
/// round, who you face, anything special, and how the mode plays. It replaces
/// a separate intro screen so the first kick is seconds away.
///
/// A tap anywhere starts the match. With [autoStartAfter] set it also starts
/// by itself after that time; modes whose rules change the controls leave it
/// null and wait for the tap. While a reward offer is being handled the timer
/// is held through [holdTimer].
class KickoffBanner extends StatefulWidget {
  const KickoffBanner({
    required this.labels,
    required this.title,
    required this.onStart,
    super.key,
    this.roundLabel,
    this.opponentName,
    this.opponentTeam,
    this.facts = const <KickoffFact>[],
    this.rules = const <String>[],
    this.rewardLabel,
    this.onReward,
    this.autoStartAfter,
    this.holdTimer = false,
    this.pitchReady = true,
  }) : assert((rewardLabel == null) == (onReward == null));

  final KickoffLabels labels;

  /// The stage or mode name.
  final String title;
  final String? roundLabel;
  final String? opponentName;
  final String? opponentTeam;
  final List<KickoffFact> facts;

  /// How the mode plays, one line each. Empty for a plain Journey match.
  final List<String> rules;
  final String? rewardLabel;
  final VoidCallback? onReward;
  final Duration? autoStartAfter;
  final bool holdTimer;

  /// False while the 3D pitch is loading: the hint says so.
  final bool pitchReady;
  final VoidCallback onStart;

  @override
  State<KickoffBanner> createState() => _KickoffBannerState();
}

class _KickoffBannerState extends State<KickoffBanner> {
  Timer? _timer;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _arm();
  }

  @override
  void didUpdateWidget(KickoffBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.holdTimer != widget.holdTimer) {
      _arm();
    }
  }

  void _arm() {
    _timer?.cancel();
    _timer = null;
    final Duration? after = widget.autoStartAfter;
    if (after != null && !widget.holdTimer && !_started) {
      _timer = Timer(after, _start);
    }
  }

  void _start() {
    // A tap while the pitch is still being prepared must not use up the single
    // start: the page ignores it, and the card would then never start again.
    if (_started || !widget.pitchReady) {
      return;
    }
    _started = true;
    _timer?.cancel();
    widget.onStart();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppThemeData theme = AppTheme.of(context);
    final String? opponent = widget.opponentName;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _start,
      child: ColoredBox(
        color: theme.palette.bgPrimary.withValues(alpha: 0.78),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Metrics.dialogMaxWidth),
              child: Padding(
                padding: const EdgeInsets.all(Sp.md),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      CardSurface(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            if (widget.roundLabel != null) ...<Widget>[
                              Text(
                                widget.roundLabel!,
                                style: theme.text.callout.copyWith(color: theme.palette.textSecondary),
                              ),
                              const SizedBox(height: Sp.xs),
                            ],
                            Text(widget.title, style: theme.text.title1),
                            if (opponent != null) ...<Widget>[
                              const SizedBox(height: Sp.md),
                              Row(
                                children: <Widget>[
                                  AppIcon(AppIcons.flag, size: IconSizes.rowLeading, color: theme.palette.accent),
                                  const SizedBox(width: Sp.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(opponent, style: theme.text.title2),
                                        if (widget.opponentTeam != null)
                                          Text(widget.opponentTeam!, style: theme.text.footnote),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            if (widget.facts.isNotEmpty) ...<Widget>[
                              const SizedBox(height: Sp.md),
                              Wrap(
                                spacing: Sp.sm,
                                runSpacing: Sp.xs,
                                children: <Widget>[
                                  for (final KickoffFact f in widget.facts)
                                    AppChip(label: f.label, icon: f.icon, tone: f.tone),
                                ],
                              ),
                            ],
                            if (widget.rules.isNotEmpty) ...<Widget>[
                              const SizedBox(height: Sp.md),
                              for (int i = 0; i < widget.rules.length; i++) ...<Widget>[
                                if (i > 0) const SizedBox(height: Sp.sm),
                                Text(widget.rules[i], style: theme.text.body),
                              ],
                            ],
                          ],
                        ),
                      ),
                      if (widget.rewardLabel != null) ...<Widget>[
                        const SizedBox(height: Sp.sm),
                        SecondaryButton(
                          label: widget.rewardLabel!,
                          icon: AppIcons.timer,
                          onPressed: widget.onReward,
                        ),
                      ],
                      const SizedBox(height: Sp.md),
                      Text(
                        widget.pitchReady ? widget.labels.tapToStart : widget.labels.preparing,
                        textAlign: TextAlign.center,
                        style: theme.text.footnote.copyWith(color: theme.palette.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
