import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:tehillah/core/config/app_config.dart';
import 'package:tehillah/core/ports/billing_port.dart';
import 'package:tehillah/platform/billing_service.dart';

const String _id = AppConfig.removeAdsProductId;

PurchaseEvent _e(PurchaseStatus s, {String id = _id}) => (productId: id, status: s);

void main() {
  group('entitlementAfter', () {
    EntitlementStatus after(EntitlementStatus current, List<PurchaseEvent> events, {bool restore = false}) =>
        entitlementAfter(current, events, productId: _id, restoreInFlight: restore);

    test('purchased and restored mean owned', () {
      expect(after(EntitlementStatus.unknown, <PurchaseEvent>[_e(PurchaseStatus.purchased)]), EntitlementStatus.owned);
      expect(after(EntitlementStatus.notOwned, <PurchaseEvent>[_e(PurchaseStatus.restored)]), EntitlementStatus.owned);
    });

    test('pending shows pending but never downgrades an owned purchase', () {
      expect(after(EntitlementStatus.notOwned, <PurchaseEvent>[_e(PurchaseStatus.pending)]), EntitlementStatus.pending);
      expect(after(EntitlementStatus.owned, <PurchaseEvent>[_e(PurchaseStatus.pending)]), EntitlementStatus.owned);
    });

    test('a cancelled or failed pending purchase falls back to not owned', () {
      expect(after(EntitlementStatus.pending, <PurchaseEvent>[_e(PurchaseStatus.canceled)]), EntitlementStatus.notOwned);
      expect(after(EntitlementStatus.pending, <PurchaseEvent>[_e(PurchaseStatus.error)]), EntitlementStatus.notOwned);
    });

    test('a cancel or error never takes away something already owned', () {
      expect(after(EntitlementStatus.owned, <PurchaseEvent>[_e(PurchaseStatus.canceled)]), EntitlementStatus.owned);
      expect(after(EntitlementStatus.owned, <PurchaseEvent>[_e(PurchaseStatus.error)]), EntitlementStatus.owned);
    });

    test('an empty answer to our own restore means the store holds no purchase', () {
      expect(after(EntitlementStatus.owned, <PurchaseEvent>[], restore: true), EntitlementStatus.notOwned);
      expect(after(EntitlementStatus.owned, <PurchaseEvent>[]), EntitlementStatus.owned);
    });

    test('other products change nothing', () {
      expect(
        after(EntitlementStatus.notOwned, <PurchaseEvent>[_e(PurchaseStatus.purchased, id: 'other')]),
        EntitlementStatus.notOwned,
      );
    });

    test('one good event wins over an error in the same batch', () {
      expect(
        after(EntitlementStatus.unknown, <PurchaseEvent>[_e(PurchaseStatus.error), _e(PurchaseStatus.restored)]),
        EntitlementStatus.owned,
      );
    });
  });
}
