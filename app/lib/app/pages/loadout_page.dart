import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/loadout_screen.dart';

/// Choose a ball and, once unlocked, a piece of keeper gear.
class LoadoutPage extends StatelessWidget {
  const LoadoutPage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return LoadoutScreen(
      labels: labelsOf(context).loadout(),
      state: s.loadout,
      onSelectBall: (String id) => s.loadout.selectBall(id),
      onSelectGear: (String? id) => s.loadout.selectGear(id),
      onBack: () => Navigator.of(context).pop(),
    );
  }
}
