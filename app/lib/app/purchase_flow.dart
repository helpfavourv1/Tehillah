import 'package:tehillah/core/ports/billing_port.dart';
import 'package:tehillah/l10n/labels.dart';
import 'package:tehillah/providers/app_scope.dart';
import 'package:tehillah/providers/feedback_provider.dart';

/// Starts the Remove Ads purchase and says what happened when the store
/// answers straight away. A purchase that completes later arrives through the
/// entitlement provider, so the screens update on their own.
Future<void> buyRemoveAds(AppServices s, Labels labels) async {
  final PurchaseOutcome outcome = await s.entitlement.buy();
  switch (outcome) {
    case PurchaseOutcome.started:
      break;
    case PurchaseOutcome.alreadyOwned:
      s.feedback.show(labels.l.feedbackRestored);
    case PurchaseOutcome.cancelled:
      s.feedback.show(labels.l.feedbackPurchaseCancelled, tone: FeedbackTone.info);
    case PurchaseOutcome.unavailable:
    case PurchaseOutcome.failed:
      s.feedback.show(labels.l.feedbackPurchaseFailed, tone: FeedbackTone.failure);
  }
}

/// Asks the store for earlier purchases and reports the result.
Future<void> restorePurchase(AppServices s, Labels labels) async {
  final bool reached = await s.entitlement.restore();
  if (!reached) {
    s.feedback.show(labels.l.feedbackRestoreFailed, tone: FeedbackTone.failure);
  } else if (s.entitlement.value.adsRemoved) {
    s.feedback.show(labels.l.feedbackRestored);
  } else {
    s.feedback.show(labels.l.feedbackRestoreNothing, tone: FeedbackTone.info);
  }
}
