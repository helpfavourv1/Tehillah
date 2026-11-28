import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/core/models/language_names.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/providers/pack_provider.dart';
import 'package:tehillah/screens/download_prompt_sheet.dart';
import 'package:tehillah/widgets/bottom_sheet.dart';

/// Opens the download prompt for [language]. It closes itself when the pack is
/// installed.
Future<void> showDownloadSheet(BuildContext context, String language) {
  final Labels labels = labelsOf(context);
  return showAppBottomSheet<void>(
    context: context,
    barrierLabel: labels.l.commonClose,
    builder: (BuildContext c) => _DownloadSheetHost(language: language),
  );
}

class _DownloadSheetHost extends StatefulWidget {
  const _DownloadSheetHost({required this.language});

  final String language;

  @override
  State<_DownloadSheetHost> createState() => _DownloadSheetHostState();
}

class _DownloadSheetHostState extends State<_DownloadSheetHost> {
  bool _closing = false;

  DownloadPhase _phase(PackStatus status) => switch (status.phase) {
        PackPhase.notInstalled || PackPhase.installed => DownloadPhase.ask,
        PackPhase.downloading => DownloadPhase.downloading,
        PackPhase.failed => DownloadPhase.failed,
        PackPhase.blocked => DownloadPhase.blocked,
      };

  void _close(AppServices s, Labels labels, {required bool installed}) {
    if (_closing) {
      return;
    }
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      if (installed) {
        s.feedback.show(labels.l.feedbackPackInstalled);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    final Labels labels = labelsOf(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.packs, s.settings]),
      builder: (BuildContext context, Widget? child) {
        final PackStatus status = s.packs.value.of(widget.language);
        if (status.phase == PackPhase.installed) {
          _close(s, labels, installed: true);
        }
        final String? code = status.error?.code;
        return DownloadPromptSheet(
          labels: labels.downloadPrompt(LanguageNames.of(widget.language)),
          phase: _phase(status),
          wifiOnly: s.settings.value.packWifiOnly,
          onWifiOnlyChanged: (bool v) =>
              s.settings.update((SettingsModel m) => m.copyWith(packWifiOnly: v)),
          onDownload: () => unawaited(
            s.packs.download(widget.language, wifiOnly: s.settings.value.packWifiOnly),
          ),
          onCancel: () => s.packs.cancel(),
          onClose: () => _close(s, labels, installed: false),
          fraction: status.progress,
          message: code == null ? null : labels.packError(code),
        );
      },
    );
  }
}
