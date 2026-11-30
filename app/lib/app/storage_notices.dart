import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/storage/progress_store.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/progress_provider.dart';
import 'package:tehillah/widgets/warning_banner.dart';

/// Puts the persistent storage warning above the navigator. Nothing is drawn
/// (zero height, no chrome) while saving works and no recovery notice is due.
///
/// Two conditions are shown, in this order: saving is broken right now (with
/// Retry), then a one-time notice about damaged or newer saved data (with
/// Dismiss). The navigator below loses the top safe-area inset while a banner
/// uses it, so screens never pad for the status bar twice.
class StorageNotices extends StatelessWidget {
  const StorageNotices({required this.services, required this.child, super.key});

  final AppServices services;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[services.progress, services.settings.saveFailed]),
      builder: (BuildContext context, Widget? _) {
        final Labels labels = labelsOf(context);
        final ProgressState state = services.progress.value;
        final bool settingsBroken = services.settings.saveFailed.value;
        final Widget? banner = _banner(labels, state, settingsBroken);
        if (banner == null) {
          return child;
        }
        final double top = MediaQuery.paddingOf(context).top;
        return Column(
          children: <Widget>[
            Padding(
              padding: EdgeInsets.only(top: top),
              child: banner,
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget? _banner(Labels labels, ProgressState state, bool settingsBroken) {
    final bool newer = state.loadStatus == ProgressLoadStatus.newerVersionReadOnly;
    if ((state.savingBroken && !newer) || settingsBroken) {
      return WarningBanner(
        message: labels.l.warningStorage,
        actionLabel: labels.l.commonRetry,
        onAction: () {
          unawaited(services.progress.retrySave());
          unawaited(services.settings.retrySave());
        },
      );
    }
    if (state.needsNotice) {
      final String message = switch (state.loadStatus) {
        ProgressLoadStatus.recoveredFromBackup => labels.l.warningRecovered,
        ProgressLoadStatus.startedClean => labels.l.warningStartedClean,
        ProgressLoadStatus.newerVersionReadOnly => labels.l.warningNewerVersion,
        _ => labels.l.warningStorage,
      };
      return WarningBanner(
        message: message,
        dismissLabel: labels.l.commonDismiss,
        onDismiss: services.progress.dismissNotice,
      );
    }
    if (newer) {
      return WarningBanner(message: labels.l.warningNewerVersion);
    }
    return null;
  }
}
