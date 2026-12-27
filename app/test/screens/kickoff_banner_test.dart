import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/screens/kickoff_banner.dart';
import 'package:tehillah/theme/icon_aliases.dart';

import '../support/test_surface.dart';
import '../support/widget_harness.dart';

Widget banner({
  required VoidCallback onStart,
  Duration? auto,
  bool hold = false,
  bool ready = true,
  VoidCallback? onReward,
}) {
  return harness(
    KickoffBanner(
      labels: const KickoffLabels(tapToStart: 'Tap to kick off', preparing: 'Preparing the pitch'),
      title: 'Garden',
      roundLabel: 'Round 1 of 3',
      opponentName: 'Keeper One',
      opponentTeam: 'Team A',
      facts: const <KickoffFact>[KickoffFact(label: 'Windy', icon: AppIcons.info)],
      rewardLabel: onReward == null ? null : 'Extra',
      onReward: onReward,
      autoStartAfter: auto,
      holdTimer: hold,
      pitchReady: ready,
      onStart: onStart,
    ),
  );
}

void main() {
  testWidgets('says the pitch is being prepared until it is ready', (WidgetTester tester) async {
    useSurface(tester);
    await tester.pumpWidget(banner(onStart: () {}, ready: false));
    expect(find.text('Preparing the pitch'), findsOneWidget);
    expect(find.text('Tap to kick off'), findsNothing);
  });

  testWidgets('shows the stage, opponent, fact and hint', (WidgetTester tester) async {
    useSurface(tester);
    await tester.pumpWidget(banner(onStart: () {}));
    expect(find.text('Garden'), findsOneWidget);
    expect(find.text('Round 1 of 3'), findsOneWidget);
    expect(find.text('Keeper One'), findsOneWidget);
    expect(find.text('Windy'), findsOneWidget);
    expect(find.text('Tap to kick off'), findsOneWidget);
  });

  testWidgets('a tap starts once', (WidgetTester tester) async {
    useSurface(tester);
    int starts = 0;
    await tester.pumpWidget(banner(onStart: () => starts++));
    await tester.tap(find.text('Garden'));
    await tester.tap(find.text('Garden'));
    expect(starts, 1);
  });

  testWidgets('a tap while the pitch is preparing does not use up the start', (WidgetTester tester) async {
    useSurface(tester);
    int starts = 0;
    await tester.pumpWidget(banner(onStart: () => starts++, ready: false));
    await tester.tap(find.text('Garden'));
    expect(starts, 0);
    await tester.pumpWidget(banner(onStart: () => starts++));
    await tester.tap(find.text('Garden'));
    expect(starts, 1);
  });

  testWidgets('auto start fires after the delay, once', (WidgetTester tester) async {
    useSurface(tester);
    int starts = 0;
    await tester.pumpWidget(banner(onStart: () => starts++, auto: const Duration(milliseconds: 2400)));
    await tester.pump(const Duration(milliseconds: 2300));
    expect(starts, 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(starts, 1);
    await tester.tap(find.text('Garden'));
    expect(starts, 1);
  });

  testWidgets('the timer waits while held', (WidgetTester tester) async {
    useSurface(tester);
    int starts = 0;
    await tester.pumpWidget(
      banner(onStart: () => starts++, auto: const Duration(seconds: 1), hold: true),
    );
    await tester.pump(const Duration(seconds: 3));
    expect(starts, 0);
  });

  testWidgets('the reward button does not start the match', (WidgetTester tester) async {
    useSurface(tester);
    int starts = 0;
    int rewards = 0;
    await tester.pumpWidget(banner(onStart: () => starts++, onReward: () => rewards++));
    await tester.tap(find.text('Extra'));
    expect(rewards, 1);
    expect(starts, 0);
  });
}
