import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:tehillah/app/labels_of.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/core/logic/date_key.dart';
import 'package:tehillah/core/logic/mode_rules.dart';
import 'package:tehillah/core/logic/reward_rules.dart';
import 'package:tehillah/core/models/daily_challenge.dart';
import 'package:tehillah/core/models/progress.dart';
import 'package:tehillah/core/ports/ads_port.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/daily_provider.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/screens/daily_bread_screen.dart';
import 'package:tehillah/screens/stage_intro_screen.dart';
import 'package:tehillah/theme/icon_aliases.dart';
import 'package:tehillah/widgets/ad_slot.dart';

/// Daily Bread: today's seeded challenge, the week strip and the reminder.
class DailyPage extends StatefulWidget {
  const DailyPage({super.key});

  @override
  State<DailyPage> createState() => _DailyPageState();
}

class _DailyPageState extends State<DailyPage> {
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_ready) {
      _ready = true;
      final AppServices s = AppScope.of(context);
      WidgetsBinding.instance.addPostFrameCallback((_) => s.daily.refreshDay());
    }
  }

  List<DailyDay> _days(Labels labels, Progress p, DateTime now) {
    final String today = DateKey.of(now);
    return <DailyDay>[
      for (int back = 6; back >= 0; back--)
        () {
          final DateTime date = DateTime(now.year, now.month, now.day - back);
          final String key = DateKey.of(date);
          final DailyRecord? record = p.dailyHistory[key];
          final DayState state;
          if (key == today) {
            state = record == null ? DayState.today : (record.won ? DayState.won : DayState.played);
          } else if (record != null) {
            state = record.won ? DayState.won : DayState.played;
          } else if (p.rescuedDays.contains(key)) {
            state = DayState.rescued;
          } else {
            state = DayState.missed;
          }
          return DailyDay(label: labels.fmt.weekdayShort(date), state: state);
        }(),
    ];
  }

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

  Future<void> _rescue(AppServices s, Labels labels, String todayKey) async {
    final RewardResult result = await s.ads.showRewarded();
    switch (result) {
      case RewardResult.earned:
        if (s.progress.restoreStreak(todayKey)) {
          s.daily.refreshDay();
          s.feedback.show(labels.l.feedbackStreakRestored);
        }
      case RewardResult.dismissed:
        break;
      case RewardResult.unavailable:
        s.feedback.show(labels.l.adRewardUnavailable, tone: FeedbackTone.info);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppServices s = AppScope.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[s.daily, s.progress]),
      builder: (BuildContext context, Widget? child) {
        final Labels labels = labelsOf(context);
        final DailyState d = s.daily.value;
        final DailyChallenge challenge = d.challenge;
        final DateTime now = DateTime.now();
        final String todayKey = DateKey.of(now);
        final DailyRecord? record = d.record;
        final bool canRescue = RewardRules.restorableDay(s.progress.progress, todayKey) != null;
        return DailyBreadScreen(
          labels: labels.daily(),
          opponentName: challenge.opponent.name,
          opponentTeam: challenge.opponent.team,
          facts: <IntroFact>[
            if (challenge.wind != 0) IntroFact(label: labels.l.factWind, icon: AppIcons.info),
            if (challenge.kicksPerSide != 5)
              IntroFact(label: labels.l.factKicks(challenge.kicksPerSide), icon: AppIcons.ball),
          ],
          result: record == null ? null : DailyResult(won: record.won, goals: record.goals),
          streak: d.streak,
          days: _days(labels, s.progress.progress, now),
          remindersOn: d.remindersOn,
          onReminders: (bool on) => unawaited(_reminders(s, labels, on)),
          onRescue: canRescue && s.ads.value.rewardedReady
              ? () => unawaited(_rescue(s, labels, todayKey))
              : null,
          onStart: () => unawaited(Navigator.of(context).pushNamed(
            AppRoutes.match,
            arguments: MatchArgs(config: ModeRules.daily(challenge), returnTo: AppRoutes.daily),
          )),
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
