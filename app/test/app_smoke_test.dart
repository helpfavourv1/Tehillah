import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tehillah/app/app.dart';
import 'package:tehillah/app/pages/home_page.dart';
import 'package:tehillah/app/pages/onboarding_page.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/utils/global_error_handler.dart';

import 'support/fake_services.dart';
import 'support/test_surface.dart';

void main() {
  testWidgets('a new player lands on onboarding', (WidgetTester tester) async {
    useSurface(tester);
    final AppServices s = await fakeServices();
    final GlobalErrorHandler errors = GlobalErrorHandler(sink: (_, __) {});
    await tester.pumpWidget(TehillahApp(services: s, errors: errors));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(OnboardingPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    errors.dispose();
  });

  testWidgets('a returning player lands on home', (WidgetTester tester) async {
    useSurface(tester);
    final AppServices s = await fakeServices(onboardingDone: true);
    final GlobalErrorHandler errors = GlobalErrorHandler(sink: (_, __) {});
    await tester.pumpWidget(TehillahApp(services: s, errors: errors));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(HomePage), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    errors.dispose();
  });
}
