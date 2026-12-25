import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/app/app.dart';
import 'package:tehillah/app/pages/match_page.dart';
import 'package:tehillah/game/scene3d/stage_3d.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/screens/kickoff_banner.dart';
import 'package:tehillah/utils/global_error_handler.dart';

import 'support/fake_services.dart';
import 'support/test_surface.dart';

void main() {
  setUpAll(() => Stage3D.debugSkipLoad = true);
  tearDownAll(() => Stage3D.debugSkipLoad = false);
  for (final bool returning in <bool>[false, true]) {
    testWidgets('launch lands on the pitch with the line-up card (returning: $returning)',
        (WidgetTester tester) async {
      useSurface(tester);
      final AppServices s = await fakeServices(onboardingDone: returning);
      final GlobalErrorHandler errors = GlobalErrorHandler(sink: (_, __) {});
      await tester.pumpWidget(TehillahApp(services: s, errors: errors));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(MatchPage), findsOneWidget);
      expect(find.byType(KickoffBanner), findsOneWidget);
      // Let the staggered start-up work run so no timer is left pending.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpWidget(const SizedBox());
      errors.dispose();
    });
  }
}
