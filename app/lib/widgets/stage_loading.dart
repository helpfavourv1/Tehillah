import 'package:flutter/widgets.dart';
import 'package:tehillah/theme/app_icon.dart';
import 'package:tehillah/theme/app_theme.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/theme/tokens.dart';

/// What the player sees while the 3D pitch is being prepared: the ball and a
/// line of text, gently pulsing. With Reduce Motion on it holds still.
class StageLoading extends StatefulWidget {
  const StageLoading({required this.label, super.key});

  final String label;

  @override
  State<StageLoading> createState() => _StageLoadingState();
}

class _StageLoadingState extends State<StageLoading> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppThemeData theme = AppTheme.of(context);
    return Semantics(
      label: widget.label,
      liveRegion: true,
      child: Center(
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.45, end: 1).animate(_pulse),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AppIcon(AppIcons.ball, size: IconSizes.hero, color: theme.palette.accent),
              const SizedBox(height: Sp.md),
              Text(
                widget.label,
                textAlign: TextAlign.center,
                style: theme.text.callout.copyWith(color: theme.palette.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
