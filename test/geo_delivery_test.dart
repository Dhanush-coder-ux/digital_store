import 'package:flutter_test/flutter_test.dart';
import 'package:digital_app/models/shop_model.dart';
import 'package:digital_app/services/delivery_eligibility_service.dart';

void main() {
  const geo = DeliveryEligibilityService();
  final shop = Shop.fromJson({
    'latitude': 10,
    'longitude': 78,
    'distance': 900,
  });
  final option = ShopDeliveryOption.fromJson({
    'type': 'DELIVERY',
    'radius': 5,
    'delivery_charge': 40,
    'charge_per_km': 10,
    'base_distance': 0.5,
    'extra_distance_step': 1,
    'pricing_model': 'DISTANCE_TIERED',
    'free_shipping_amount': 500,
  });
  DeliveryEligibilityResult quote(double? km, [double total = 100]) => geo
      .evaluateOptions(options: [option], customerDistance: km, subtotal: total)
      .single;

  test('actual pin overrides old search distance', () {
    expect(geo.distanceTo(shop, 10, 78), 0);
    expect(geo.distanceTo(shop, 10.001, 78), closeTo(.111195, .000001));
    expect(geo.distanceTo(shop, 10.1, 78), closeTo(11.1195, .0001));
    expect(geo.distanceTo(shop, null, 78), isNull);
    expect(geo.distanceTo(shop, 0, 0), isNull);
    expect(geo.distanceTo(shop, 91, 78), isNull);
    expect(
      geo.distanceTo(
        Shop.fromJson({
          'address': {'latitude': 10, 'longitude': 78},
        }),
        10,
        78,
      ),
      0,
    );
  });
  test('metres, exact steps, radius and free delivery', () {
    for (final entry in <double, double>{
      0: 40,
      .499: 40,
      .5: 40,
      .501: 50,
      1.5: 50,
      1.501: 60,
      5: 90,
    }.entries) {
      expect(quote(entry.key).calc!.fee, entry.value);
    }
    expect(quote(5, 500).calc!.fee, 0);
    expect(quote(5.001, 600).isEligible, isFalse);
    expect(quote(null).isEligible, isFalse);
  });
  test('card price follows the selected location and subtotal', () {
    final store = Shop.fromJson({'delivery_options': [option.raw]});
    expect(geo.storeFee(store, .5, 80), '₹40 · Free at ₹500');
    expect(geo.storeFee(store, 1, 80), '₹50 · Free at ₹500');
    expect(geo.storeFee(store, 1, 500), 'Free delivery');
    expect(geo.storeFee(store, 6, 500), 'Unavailable');
  });
  test('pickup still requires the configured radius', () {
    final pickup = ShopDeliveryOption.fromJson({
      'type': 'PICKUP_ONLY',
      'radius': 1,
    });
    expect(
      geo
          .evaluateOptions(options: [pickup], customerDistance: 1)
          .single
          .calc!
          .fee,
      0,
    );
    expect(
      geo
          .evaluateOptions(options: [pickup], customerDistance: 1.01)
          .single
          .isEligible,
      isFalse,
    );
  });
}
