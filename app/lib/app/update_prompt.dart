import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/config/app_config.dart';
import 'package:tehillah/core/logic/update_rules.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/widgets/app_dialog.dart';

/// The soft update prompt. Shown at most once per run, only when the remote
/// flags name a newer build than this one and the player has not said "Later"
/// for it. Returns true when a prompt was shown.
Future<bool> maybePromptUpdate(BuildContext context, AppServices s) async {
  final int latest = s.flags.value.latestBuild;
  if (!UpdateRules.shouldPrompt(
    currentBuild: AppConfig.buildNumber,
    latestBuild: latest,
    dismissedBuild: s.settings.value.dismissedUpdateBuild,
  )) {
    return false;
  }
  final Labels labels = labelsOf(context);
  final bool update = await showConfirmDialog(
    context: context,
    barrierLabel: labels.l.commonClose,
    title: labels.l.updateTitle,
    message: labels.l.updateBody,
    confirmLabel: labels.l.updateAction,
    cancelLabel: labels.l.updateLater,
  );
  if (update) {
    unawaited(s.url.openLink(AppConfig.storeListingUrl));
  } else {
    s.settings.update((SettingsModel m) => m.copyWith(dismissedUpdateBuild: latest));
  }
  return true;
}
