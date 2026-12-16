/// Fixed values the owner supplied. Nothing here is secret.
abstract final class AppConfig {
  static const String applicationId = 'com.zdmgold.tehillah';
  static const String siteOrigin = 'https://tehillah.helpfavourv1.workers.dev';
  static const String manifestUrl = '$siteOrigin/scripture/manifest.json';
  static const String flagsUrl = '$siteOrigin/flags.json';
  static const String privacyUrl = '$siteOrigin/privacy';
  static const String supportUrl = '$siteOrigin/support';
  static const String supportEmail = 'stmakarios@gmail.com';

  /// The version name shown in Settings: the part before the plus sign in
  /// `version:` in pubspec.yaml.
  static const String versionName = '1.0.0';

  /// The build number of this version: the number after the plus sign in
  /// `version:` in pubspec.yaml. A test keeps the two equal.
  static const int buildNumber = 1;

  /// Where this build's store listing lives: updates and ratings open it.
  /// The Amazon Appstore build changes this one line.
  static const String storeListingUrl =
      'https://play.google.com/store/apps/details?id=$applicationId';

  /// Whether this build's store sells Remove Ads. The Amazon Appstore build
  /// turns it off, and the Upgrade page then says so plainly.
  static const bool removeAdsOffered = true;

  /// The one purchase: removes the banner and interstitials.
  static const String removeAdsProductId = 'com.zdmgold.tehillah.removeads';
}
