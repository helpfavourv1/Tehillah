import 'package:flutter/widgets.dart';
import 'package:tehillah/core/ads/consent_tracker.dart';
import 'package:tehillah/core/models/settings_model.dart';
import 'package:tehillah/core/ports/rating_port.dart';
import 'package:tehillah/core/storage/progress_store.dart';
import 'package:tehillah/core/verses/verse_repository.dart';
import 'package:tehillah/providers/achievements_provider.dart';
import 'package:tehillah/providers/ad_provider.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/bookmark_provider.dart';
import 'package:tehillah/providers/consent_provider.dart';
import 'package:tehillah/providers/daily_provider.dart';
import 'package:tehillah/providers/entitlement_provider.dart';
import 'package:tehillah/providers/feedback_provider.dart';
import 'package:tehillah/providers/flags_provider.dart';
import 'package:tehillah/providers/loadout_provider.dart';
import 'package:tehillah/providers/locale_provider.dart';
import 'package:tehillah/providers/match_provider.dart';
import 'package:tehillah/providers/pack_provider.dart';
import 'package:tehillah/providers/progress_provider.dart';
import 'package:tehillah/providers/reader_provider.dart';
import 'package:tehillah/providers/settings_provider.dart';
import 'package:tehillah/providers/theme_provider.dart';
import 'package:tehillah/providers/verse_provider.dart';

import '../fakes/fake_ports.dart';
import '../fakes/fake_storage.dart';

final class FakeRating implements RatingPort {
  @override
  Future<bool> requestReview() async => false;
}

/// Every service the app uses, built on fakes. Nothing touches the device.
Future<AppServices> fakeServices({
  bool onboardingDone = false,
  FakeStorage? storage,
}) async {
  final FakeLog log = FakeLog();
  final FakeStorage store = storage ?? FakeStorage();
  final SettingsProvider settings = SettingsProvider(store, log);
  await settings.load();
  settings.update((SettingsModel m) => m.copyWith(onboardingDone: onboardingDone));
  final ThemeProvider theme = ThemeProvider(settings);
  final LocaleProvider locale = LocaleProvider(settings);
  final ProgressProvider progress = ProgressProvider(ProgressStore(store, log), log);
  await progress.load();
  progress.beginSession();

  final FakeConnectivity connectivity = FakeConnectivity();
  final FakeNotifications notifications = FakeNotifications();
  final FlagsProvider flags = FlagsProvider(FakeFlags(), log);
  final EntitlementProvider entitlement = EntitlementProvider(FakeBilling(), log);
  final ConsentProvider consent = ConsentProvider(ConsentTracker(FakeConsent(), store, log));
  final AdProvider ads = AdProvider(
    ads: FakeAds(),
    consent: consent,
    entitlement: entitlement,
    flags: flags,
    progress: progress,
    log: log,
  );
  final FakePacks packService = FakePacks();
  final PackProvider packs = PackProvider(
    packs: packService,
    connectivity: connectivity,
    flags: flags,
    log: log,
  );
  final ReaderProvider reader = ReaderProvider(
    packs: packService,
    locale: locale,
    settings: settings,
    packState: packs,
    storage: store,
    log: log,
  );
  final VerseRepository repository = VerseRepository.parse(
    curatedJson: '{"schemaVersion":1,"verses":[{"id":"a","ref":"Ps.46.10","moments":["miss","win"]}]}',
    textJsonByLanguage: <String, String>{
      'en': '{"schemaVersion":1,"language":"en","translationId":"EN","texts":{"a":"Be still."}}',
    },
  );
  return AppServices(
    log: log,
    storage: store,
    share: FakeShare(),
    url: FakeUrl(),
    haptics: FakeHaptics(),
    audio: FakeAudio(),
    commentary: FakeCommentary(),
    connectivity: connectivity,
    notifications: notifications,
    verseRepository: repository,
    settings: settings,
    theme: theme,
    locale: locale,
    progress: progress,
    loadout: LoadoutProvider(progress),
    entitlement: entitlement,
    flags: flags,
    consent: consent,
    ads: ads,
    daily: DailyProvider(
      progress: progress,
      settings: settings,
      notifications: notifications,
      log: log,
    ),
    verses: VerseProvider(repository, locale, () => <String>['en']),
    achievements: AchievementsProvider(progress),
    match: MatchProvider(log),
    packs: packs,
    reader: reader,
    bookmarks: BookmarkProvider(progress),
    feedback: FeedbackProvider(),
    rating: FakeRating(),
    bannerBuilder: (BuildContext context, int widthDp) => const SizedBox.shrink(),
  );
}
