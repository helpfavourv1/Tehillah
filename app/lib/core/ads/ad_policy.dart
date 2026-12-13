import 'package:tehillah/core/models/remote_flags.dart';
import 'package:tehillah/core/ports/billing_port.dart';

/// Everything the ad decision reads, gathered in one value so the rules below
/// are a pure function that tests can run through a truth table.
final class AdInputs {
  const AdInputs({
    required this.canRequestAds,
    required this.entitlement,
    required this.flags,
  });

  /// UMP's answer. False until consent is known, and while a form is required
  /// and unanswered.
  final bool canRequestAds;

  final EntitlementStatus entitlement;
  final RemoteFlags flags;
}

/// The ad rules from the blueprint, section 7.
abstract final class AdPolicy {
  /// Banner and interstitial ads may be requested. They need consent, the
  /// remote switch, and a store answer of "not owned": while the store has not
  /// answered (or a purchase is pending) no ad is requested, so a buyer never
  /// sees one flash up.
  static bool bannerAndInterstitialBase(AdInputs i) =>
      i.canRequestAds &&
      i.flags.adsEnabled &&
      i.entitlement == EntitlementStatus.notOwned;

  static bool banner(AdInputs i) => bannerAndInterstitialBase(i);

  /// An interstitial may be loaded now.
  static bool interstitialLoad(AdInputs i) =>
      bannerAndInterstitialBase(i) && i.flags.interstitialsEnabled;

  /// An interstitial may be shown now. The result screen shows one every
  /// time the player leaves it, as long as one is loaded and the rules above
  /// allow it. Nothing limits how often.
  static bool interstitialShow(AdInputs i) => interstitialLoad(i);

  /// A rewarded ad may be offered. It is the player's own choice, so it stays
  /// available after Remove Ads, but it still needs consent and the switch.
  static bool rewarded(AdInputs i) =>
      i.canRequestAds && i.flags.adsEnabled && i.flags.rewardedEnabled;
}
