import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/screens/rewards_screen.dart';
import 'package:tehillah/theme/icon_aliases.dart';

import '../support/test_surface.dart';
import '../support/widget_harness.dart';

const RewardsLabels _labels = RewardsLabels(
  title: 'Rewards',
  back: 'Back',
  intro: 'Watching is always your choice.',
  ready: 'Ready',
  loading: 'Loading an ad',
  off: 'Not available right now',
);

const List<RewardEntry> _entries = <RewardEntry>[
  RewardEntry(id: 'a', icon: AppIcons.lamp, title: 'Extra Selah', body: 'One more pause.'),
  RewardEntry(id: 'b', icon: AppIcons.retry, title: 'Retry', body: 'Play it again.'),
];

Widget _screen(RewardStatus status) => RewardsScreen(
      labels: _labels,
      entries: _entries,
      status: status,
      onBack: () {},
    );

void main() {
  testWidgets('lists every reward with what it gives', (WidgetTester tester) async {
    useSurface(tester, const Size(360, 900));
    await tester.pumpWidget(harness(_screen(RewardStatus.ready)));
    expect(find.text('Watching is always your choice.'), findsOneWidget);
    expect(find.text('Extra Selah'), findsOneWidget);
    expect(find.text('One more pause.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('says whether an ad is ready, loading or unavailable', (WidgetTester tester) async {
    useSurface(tester, const Size(360, 900));
    await tester.pumpWidget(harness(_screen(RewardStatus.ready)));
    expect(find.text('Ready'), findsOneWidget);
    await tester.pumpWidget(harness(_screen(RewardStatus.loading)));
    expect(find.text('Loading an ad'), findsOneWidget);
    await tester.pumpWidget(harness(_screen(RewardStatus.off)));
    expect(find.text('Not available right now'), findsOneWidget);
  });
}
