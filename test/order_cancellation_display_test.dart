// test/order_cancellation_display_test.dart
//
// Unit tests for order cancellation display formatting in digital_store.
// Ensures "Cancelled by <Shop Name>" is shown for shop cancellations
// and "Cancelled by you" is shown for customer cancellations.

import 'package:flutter_test/flutter_test.dart';
import 'package:digital_app/models/order_model.dart';

void main() {
  group('Order Cancellation Display Formatting', () {
    test('Shows "Cancelled by you" when cancelled by customer (source DIGITAL_STORE)', () {
      const order = ApiOrder(
        id: 'ord-101',
        shopId: 'shop-1',
        shopName: 'Sivarajan Shop 5',
        status: 'CANCELLED',
        totalAmount: 450,
        additionalInfos: {
          'cancelled_by_source': 'DIGITAL_STORE',
          'cancelled_by': 'Customer',
          'cancelled_by_label': 'Cancelled by Customer',
        },
      );

      expect(order.cancelledByDisplay, 'Cancelled by you');
      expect(order.getCancelledByDisplay('Sivarajan Shop 5'), 'Cancelled by you');
    });

    test('Shows "Cancelled by you" when cancelled by user with DIGITAL in source or label', () {
      const order = ApiOrder(
        id: 'ord-102',
        shopId: 'shop-1',
        status: 'CANCELED',
        totalAmount: 300,
        additionalInfos: {
          'cancelled_by_source': 'DIGITAL',
          'cancelled_by_label': 'Cancelled by you',
        },
      );

      expect(order.cancelledByDisplay, 'Cancelled by you');
    });

    test('Shows "Cancelled by <Shop Name>" when cancelled by shop/merchant and shopName is in order', () {
      const order = ApiOrder(
        id: 'ord-103',
        shopId: 'shop-1',
        shopName: 'Sivarajan Shop 5',
        status: 'CANCELLED',
        totalAmount: 1200,
        additionalInfos: {
          'cancelled_by_source': 'INVENTQ',
          'cancelled_by': 'InventQ',
          'cancelled_by_label': 'Cancelled manually by InventQ',
        },
      );

      expect(order.cancelledByDisplay, 'Cancelled by Sivarajan Shop 5');
    });

    test('Shows "Cancelled by <Shop Name>" when shop name is passed as override', () {
      const order = ApiOrder(
        id: 'ord-104',
        shopId: 'shop-1',
        status: 'CANCELLED',
        totalAmount: 1200,
        additionalInfos: {
          'cancelled_by_source': 'INVENTQ',
          'cancelled_by': 'InventQ',
          'cancelled_by_label': 'Cancelled manually by InventQ',
        },
      );

      expect(order.getCancelledByDisplay('Sivarajan Shop 5'), 'Cancelled by Sivarajan Shop 5');
    });

    test('Replaces legacy "Cancelled manually by InventQ" with "Cancelled by <Shop Name>"', () {
      const order = ApiOrder(
        id: 'ord-105',
        shopId: 'shop-1',
        status: 'CANCELLED',
        totalAmount: 500,
        additionalInfos: {
          'cancelled_by_label': 'Cancelled manually by InventQ',
          'shop_name': 'My Supermarket',
        },
      );

      expect(order.cancelledByDisplay, 'Cancelled by My Supermarket');
    });

    test('Falls back to "Cancelled by Shop" if no shop name is available', () {
      const order = ApiOrder(
        id: 'ord-106',
        shopId: 'shop-1',
        status: 'CANCELLED',
        totalAmount: 500,
        additionalInfos: {
          'cancelled_by_source': 'INVENTQ',
          'cancelled_by': 'InventQ',
        },
      );

      expect(order.cancelledByDisplay, 'Cancelled by Shop');
    });

    test('Returns null for non-cancelled orders', () {
      const order = ApiOrder(
        id: 'ord-107',
        shopId: 'shop-1',
        status: 'DELIVERED',
        totalAmount: 500,
      );

      expect(order.cancelledByDisplay, isNull);
      expect(order.getCancelledByDisplay('Sivarajan Shop 5'), isNull);
    });

    test('Parses shop_name properly from JSON', () {
      final json = {
        'id': 'ord-108',
        'shop_id': 'shop-1',
        'status': 'CANCELLED',
        'total_amount': 250,
        'shop_name': 'Fresh Grocery Mart',
        'additional_infos': {
          'cancelled_by_source': 'INVENTQ',
          'cancelled_by_label': 'Cancelled manually by InventQ',
        },
      };

      final parsed = ApiOrder.fromJson(json);
      expect(parsed.shopName, 'Fresh Grocery Mart');
      expect(parsed.cancelledByDisplay, 'Cancelled by Fresh Grocery Mart');
    });
  });
}
