import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/purchase_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/config/app_config.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/entitlement_provider.dart';
import 'package:tehillah/screens/upgrade_screen.dart';

/// Remove Ads. An optional page reached from Settings, never a blocking modal.
class UpgradePage extends StatelessWidget {
  const UpgradePage({super.key});

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: s.entitlement,
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final Entitlement e = s.entitlement.value;
        return UpgradeScreen(
          labels: labels.upgrade(),
          status: e.status,
          restoring: e.restoring,
          priceLabel: e.priceLabel,
          offered: AppConfig.removeAdsOffered,
          onBuy: () => unawaited(buyRemoveAds(s, labels)),
          onRestore: () => unawaited(restorePurchase(s, labels)),
          onRewards: () => unawaited(Navigator.of(context).pushNamed(AppRoutes.rewards)),
          onBack: () => Navigator.of(context).pop(),
        );
      },
    );
  }
}
