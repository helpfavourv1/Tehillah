import 'package:flutter/widgets.dart';
import 'package:tehillah/app/pages/achievements_page.dart';
import 'package:tehillah/app/pages/bookmarks_page.dart';
import 'package:tehillah/app/pages/daily_page.dart';
import 'package:tehillah/app/pages/home_page.dart';
import 'package:tehillah/app/pages/intro_page.dart';
import 'package:tehillah/app/pages/journey_page.dart';
import 'package:tehillah/app/pages/licenses_page.dart';
import 'package:tehillah/app/pages/loadout_page.dart';
import 'package:tehillah/app/pages/match_page.dart';
import 'package:tehillah/app/pages/modes_page.dart';
import 'package:tehillah/app/pages/onboarding_page.dart';
import 'package:tehillah/app/pages/reader_page.dart';
import 'package:tehillah/app/pages/reader_search_page.dart';
import 'package:tehillah/app/pages/result_page.dart';
import 'package:tehillah/app/pages/settings_page.dart';
import 'package:tehillah/app/pages/sling_page.dart';
import 'package:tehillah/app/pages/upgrade_page.dart';
import 'package:tehillah/app/pages/verse_library_page.dart';
import 'package:tehillah/app/play_args.dart';
import 'package:tehillah/core/models/verse_ref.dart';
import 'package:tehillah/theme/tokens.dart';

/// Every route name in the app, in one place.
abstract final class AppRoutes {
  static const String home = '/';
  static const String onboarding = '/onboarding';
  static const String journey = '/journey';
  static const String modes = '/modes';
  static const String daily = '/daily';
  static const String verses = '/verses';
  static const String achievements = '/achievements';
  static const String settings = '/settings';
  static const String loadout = '/loadout';
  static const String intro = '/intro';
  static const String match = '/match';
  static const String result = '/result';
  static const String sling = '/sling';
  static const String reader = '/reader';
  static const String readerSearch = '/reader/search';
  static const String bookmarks = '/bookmarks';
  static const String upgrade = '/upgrade';
  static const String licenses = '/licenses';
}

/// Page transitions: a fade with a 20 px slide, 350 ms in and 280 ms out.
/// With Reduce Motion on, an instant opacity change.
PageRoute<T> appRoute<T>(RouteSettings settings, WidgetBuilder builder) {
  return PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (BuildContext context, Animation<double> a, Animation<double> b) => builder(context),
    transitionDuration: Motion.push,
    reverseTransitionDuration: Motion.pop,
    transitionsBuilder: (BuildContext context, Animation<double> animation,
        Animation<double> secondary, Widget child) {
      final bool reduce = MediaQuery.disableAnimationsOf(context);
      final Animation<double> curved =
          CurvedAnimation(parent: animation, curve: Curves.easeInOut, reverseCurve: Curves.easeInOut);
      final Widget faded = FadeTransition(opacity: curved, child: child);
      if (reduce) {
        return faded;
      }
      final bool rtl = Directionality.of(context) == TextDirection.rtl;
      return SlideTransition(
        position: Tween<Offset>(begin: Offset(rtl ? -0.05 : 0.05, 0), end: Offset.zero).animate(curved),
        child: faded,
      );
    },
  );
}

/// Builds the route for [settings], or null for a name the app does not own.
Route<Object?>? onGenerateRoute(RouteSettings settings) {
  switch (settings.name) {
    case AppRoutes.onboarding:
      return appRoute<Object?>(settings, (BuildContext c) => const OnboardingPage());
    case AppRoutes.journey:
      return appRoute<Object?>(settings, (BuildContext c) => const JourneyPage());
    case AppRoutes.modes:
      return appRoute<Object?>(settings, (BuildContext c) => const ModesPage());
    case AppRoutes.achievements:
      return appRoute<Object?>(settings, (BuildContext c) => const AchievementsPage());
    case AppRoutes.loadout:
      return appRoute<Object?>(settings, (BuildContext c) => const LoadoutPage());
    case AppRoutes.daily:
      return appRoute<Object?>(settings, (BuildContext c) => const DailyPage());
    case AppRoutes.intro:
      final Object? intro = settings.arguments;
      return intro is IntroArgs
          ? appRoute<Object?>(settings, (BuildContext c) => IntroPage(args: intro))
          : null;
    case AppRoutes.match:
      final Object? match = settings.arguments;
      return match is MatchArgs
          ? appRoute<Object?>(settings, (BuildContext c) => MatchPage(args: match))
          : null;
    case AppRoutes.result:
      final Object? result = settings.arguments;
      return result is ResultArgs
          ? appRoute<Object?>(settings, (BuildContext c) => ResultPage(args: result))
          : null;
    case AppRoutes.sling:
      final Object? back = settings.arguments;
      return back is String
          ? appRoute<Object?>(settings, (BuildContext c) => SlingPage(returnTo: back))
          : null;
    case AppRoutes.verses:
      return appRoute<Object?>(settings, (BuildContext c) => const VerseLibraryPage());
    case AppRoutes.reader:
      final Object? ref = settings.arguments;
      return appRoute<Object?>(
        settings,
        (BuildContext c) => ReaderPage(ref: ref is VerseRef ? ref : null),
      );
    case AppRoutes.readerSearch:
      return appRoute<Object?>(settings, (BuildContext c) => const ReaderSearchPage());
    case AppRoutes.bookmarks:
      return appRoute<Object?>(settings, (BuildContext c) => const BookmarksPage());
    case AppRoutes.settings:
      return appRoute<Object?>(settings, (BuildContext c) => const SettingsPage());
    case AppRoutes.upgrade:
      return appRoute<Object?>(settings, (BuildContext c) => const UpgradePage());
    case AppRoutes.licenses:
      return appRoute<Object?>(settings, (BuildContext c) => const LicensesPage());
    case AppRoutes.home:
      return appRoute<Object?>(settings, (BuildContext c) => const HomePage());
    default:
      return null;
  }
}

/// A name nobody owns lands on Home, never on a blank screen.
Route<Object?> onUnknownRoute(RouteSettings settings) =>
    appRoute<Object?>(settings, (BuildContext c) => const HomePage());
