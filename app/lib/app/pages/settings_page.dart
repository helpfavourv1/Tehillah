import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/boot.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/purchase_flow.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/config/app_config.dart';
import 'package:tehillah/core/models/language_codes.dart';
import 'package:tehillah/core/models/language_names.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/daily_provider.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/screens/app_language_sheet.dart';
import 'package:tehillah/screens/reminder_time_sheet.dart';
import 'package:tehillah/screens/settings_screen.dart';
import 'package:tehillah/widgets/ad_slot.dart';
import 'package:tehillah/widgets/app_dialog.dart';
import 'package:tehillah/widgets/bottom_sheet.dart';

/// Settings: appearance, play, reminders, reading, purchases, data and about.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _push(BuildContext context, String route) =>
      unawaited(Navigator.of(context).pushNamed(route));

  Future<void> _reminders(AppServices s, Labels labels, bool on) async {
    if (!on) {
      await s.daily.disableReminders();
      return;
    }
    final ReminderOutcome outcome = await s.daily.enableReminders(
      title: labels.l.notifyTitle,
      body: labels.l.notifyBody,
    );
    switch (outcome) {
      case ReminderOutcome.enabled:
        break;
      case ReminderOutcome.denied:
      case ReminderOutcome.deniedForever:
        s.feedback.show(labels.l.feedbackReminderDenied, tone: FeedbackTone.info);
      case ReminderOutcome.failed:
        s.feedback.show(labels.l.feedbackReminderFailed, tone: FeedbackTone.failure);
    }
  }

  void _reminderTime(BuildContext context, AppServices s, Labels labels) {
    unawaited(showAppBottomSheet<void>(
      context: context,
      title: labels.l.setReminderTime,
      barrierLabel: labels.l.commonClose,
      builder: (BuildContext c) => ReminderTimeSheet(
        labels: labels.reminderTime(),
        minuteOfDay: s.settings.value.reminderMinuteOfDay,
        onSave: (int minute) {
          Navigator.of(c).pop();
          unawaited(s.daily.setReminderTime(
            minute,
            title: labels.l.notifyTitle,
            body: labels.l.notifyBody,
          ));
        },
      ),
    ));
  }

  void _appLanguage(BuildContext context, AppServices s, Labels labels) {
    final String current = s.locale.value.appLanguage(deviceLanguages());
    unawaited(showAppBottomSheet<void>(
      context: context,
      title: labels.l.setLanguage,
      barrierLabel: labels.l.commonClose,
      builder: (BuildContext c) => AppLanguageSheet(
        labels: labels.appLanguage(LanguageNames.of(_deviceLanguage())),
        languages: <LanguageChoice>[
          for (final ({String code, String name}) l in LanguageNames.all)
            LanguageChoice(code: l.code, name: l.name),
        ],
        selectedCode: s.settings.value.appLocale == null ? null : current,
        onPick: (String? code) {
          if (code == null) {
            s.locale.followDeviceLanguage();
          } else {
            s.locale.setAppLanguage(code);
          }
          Navigator.of(c).pop();
        },
      ),
    ));
  }

  String _deviceLanguage() {
    for (final String code in deviceLanguages()) {
      if (LanguageCodes.isSupported(code)) {
        return code;
      }
    }
    return 'en';
  }

  Future<void> _deleteBibles(BuildContext context, AppServices s, Labels labels) async {
    final bool yes = await showConfirmDialog(
      context: context,
      barrierLabel: labels.l.commonClose,
      title: labels.l.setDeleteTitle,
      message: labels.l.setDeleteMessage,
      confirmLabel: labels.l.setDeleteConfirm,
      cancelLabel: labels.l.commonCancel,
      destructive: true,
    );
    if (!yes) {
      return;
    }
    for (final String code in LanguageCodes.all) {
      if (s.packs.value.isInstalled(code)) {
        await s.packs.delete(code);
      }
    }
    final bool left = LanguageCodes.all.any(s.packs.value.isInstalled);
    s.feedback.show(
      left ? labels.l.feedbackDeleteFailed : labels.l.feedbackBiblesDeleted,
      tone: left ? FeedbackTone.failure : FeedbackTone.success,
    );
    await s.reader.load();
  }

  Future<void> _emailLog(AppServices s, Labels labels) async {
    final String lines = await s.log.exportText();
    final bool ok = await s.url.openMail(
      to: AppConfig.supportEmail,
      subject: labels.l.errorMailSubject,
      body: lines,
    );
    if (!ok) {
      s.feedback.show(labels.l.feedbackLogFailed, tone: FeedbackTone.failure);
    }
  }

  Future<void> _open(AppServices s, Labels labels, String url) async {
    if (!await s.url.openLink(url)) {
      s.feedback.show(labels.l.feedbackLinkFailed, tone: FeedbackTone.failure);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        s.settings,
        s.locale,
        s.entitlement,
        s.consent,
        s.packs,
      ]),
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final SettingsModel m = s.settings.value;
        final int minute = m.reminderMinuteOfDay;
        final int bibles = <String>[
          for (final String c in LanguageCodes.all)
            if (s.packs.value.isInstalled(c)) c,
        ].length;
        return SettingsScreen(
          labels: labels.settings(version: AppConfig.versionName, build: '${AppConfig.buildNumber}'),
          themeChoice: m.themeChoice,
          onTheme: s.theme.setChoice,
          appLanguageName: LanguageNames.of(s.locale.value.appLanguage(deviceLanguages())),
          onAppLanguage: () => _appLanguage(context, s, labels),
          inputScheme: m.inputScheme,
          onInputScheme: (InputScheme v) =>
              s.settings.update((SettingsModel x) => x.copyWith(inputScheme: v)),
          soundOn: m.soundOn,
          onSound: (bool v) => s.settings.update((SettingsModel x) => x.copyWith(soundOn: v)),
          musicOn: m.musicOn,
          onMusic: (bool v) => s.settings.update((SettingsModel x) => x.copyWith(musicOn: v)),
          hapticsOn: m.hapticsOn,
          onHaptics: (bool v) => s.settings.update((SettingsModel x) => x.copyWith(hapticsOn: v)),
          commentaryOn: m.commentaryOn,
          onCommentary: (bool v) =>
              s.settings.update((SettingsModel x) => x.copyWith(commentaryOn: v)),
          remindersOn: m.remindersOn,
          onReminders: (bool on) => unawaited(_reminders(s, labels, on)),
          reminderTimeLabel: labels.fmt.time(minute ~/ 60, minute % 60),
          onReminderTime: () => _reminderTime(context, s, labels),
          onOpenReader: () => _push(context, AppRoutes.reader),
          adsRemoved: s.entitlement.value.adsRemoved,
          priceLabel: s.entitlement.value.priceLabel,
          onUpgrade: () => _push(context, AppRoutes.upgrade),
          restoring: s.entitlement.value.restoring,
          onRestore: () => unawaited(restorePurchase(s, labels)),
          showPrivacyChoices: s.consent.value.privacyOptionsRequired,
          onPrivacyChoices: () => unawaited(s.consent.openPrivacyOptions()),
          downloadedBibles: bibles,
          onDeleteBibles: () => unawaited(_deleteBibles(context, s, labels)),
          onEmailLog: () => unawaited(_emailLog(s, labels)),
          onLicenses: () => _push(context, AppRoutes.licenses),
          onRewards: () => _push(context, AppRoutes.rewards),
          onPrivacyPolicy: () => unawaited(_open(s, labels, AppConfig.privacyUrl)),
          onSupport: () => unawaited(_open(s, labels, AppConfig.supportUrl)),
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
