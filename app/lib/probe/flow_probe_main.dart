// CI-only: boots the real app and walks it through every screen that needs no
// match, once in English and then in right-to-left and CJK languages. Each stop
// logs `SPIKE shot: <name>` once the screen has settled; tools/emulator_probe.sh
// (PROBE_SYNC=1) takes a screenshot at every such line.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:tehillah/app/app.dart';
import 'package:tehillah/app/boot.dart';
import 'package:tehillah/app/router.dart';
import 'package:tehillah/providers/app_scope.dart';

const List<String> _routes = <String>[
  AppRoutes.journey,
  AppRoutes.modes,
  AppRoutes.daily,
  AppRoutes.verses,
  AppRoutes.achievements,
  AppRoutes.rewards,
  AppRoutes.loadout,
  AppRoutes.settings,
  AppRoutes.upgrade,
  AppRoutes.licenses,
  AppRoutes.bookmarks,
  AppRoutes.reader,
  AppRoutes.readerSearch,
];

/// The languages to revisit a few screens in, after the English pass.
const List<String> _languages = <String>['ar', 'he', 'ja', 'de'];
const List<String> _languageRoutes = <String>[
  AppRoutes.journey,
  AppRoutes.settings,
  AppRoutes.verses,
  AppRoutes.upgrade,
];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final Boot started = await boot();
  runApp(TehillahApp(services: started.services, errors: started.errors));
  unawaited(_drive(started.services));
}

NavigatorState? _navigator() {
  NavigatorState? found;
  void visit(Element element) {
    if (found != null) {
      return;
    }
    if (element is StatefulElement && element.state is NavigatorState) {
      found = element.state as NavigatorState;
      return;
    }
    element.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement?.visitChildren(visit);
  return found;
}

Future<void> _pause(int seconds) => Future<void>.delayed(Duration(seconds: seconds));

Future<void> _shot(String name) async {
  await _pause(4);
  debugPrint('SPIKE shot: $name');
  await _pause(4);
}

Future<void> _visit(String route) async {
  final NavigatorState? nav = _navigator();
  if (nav == null) {
    debugPrint('SPIKE flow: no navigator for $route');
    return;
  }
  unawaited(nav.pushNamed(route));
  await _shot(route);
  nav.popUntil((Route<Object?> r) => r.isFirst);
  await _pause(1);
}

Future<void> _drive(AppServices services) async {
  debugPrint('SPIKE clips: probe ready');
  // The app opens on the pitch with the line-up card; give the 3D scene time to load.
  await _pause(70);
  await _shot('kickoff');
  _navigator()?.popUntil((Route<Object?> r) => r.isFirst);
  await _pause(2);
  await _shot('home');
  for (final String route in _routes) {
    await _visit(route);
  }
  for (final String language in _languages) {
    services.settings.update((current) => current.copyWith(appLocale: language));
    await _pause(2);
    await _shot('home-$language');
    for (final String route in _languageRoutes) {
      await _visit(route);
    }
  }
  debugPrint('SPIKE flow: done');
}
