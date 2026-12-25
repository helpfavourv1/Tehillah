import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/config/app_config.dart';
import 'package:tehillah/core/ports/log_port.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/widgets/error_state_view.dart';

/// What the player sees when the 3D pitch could not be loaded: the standard
/// error screen with a retry. There is no flat stage to fall back to.
class StageFailed extends StatelessWidget {
  const StageFailed({required this.onRetry, super.key});

  static const String code = 'stage-3d-unavailable';

  final VoidCallback onRetry;

  Future<void> _report(AppServices s, Labels labels) async {
    final String lines = await s.log.exportText();
    await s.url.openMail(
      to: AppConfig.supportEmail,
      subject: labels.l.errorMailSubject,
      body: '$code\n\n$lines',
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final Labels labels = labelsOf(context);
    return ErrorStateView(
      title: labels.l.errorTitle,
      message: labels.l.errorMessage,
      retryLabel: labels.l.errorRetry,
      onRetry: onRetry,
      reportLabel: labels.l.errorReport,
      onReport: () {
        s.log.log(LogLevel.info, 'stage', 'report requested for $code');
        unawaited(_report(s, labels));
      },
      detail: code,
    );
  }
}
