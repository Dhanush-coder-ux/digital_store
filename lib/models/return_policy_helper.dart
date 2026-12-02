// lib/models/return_policy_helper.dart
//
// Centralized Return & Refund Policy Resolver for Digital Store.
// Handles inheriting Store Default Policy or applying Product-specific Policy Overrides.
//

import 'dart:convert';
import 'shop_model.dart';
import 'product_model.dart';
import 'cart_session_model.dart';
import 'order_model.dart';

class ReturnPolicyInfo {
  final String title;
  final String? subtitle;
  final String details;
  final String refundText;
  final bool isReturnable;
  final bool isExchangeOnly;
  final String type; // 'no_returns', 'exchange_only', '7_days_return', 'damaged_only', 'custom'
  final bool isOverridden; // true if product specifically overrode store policy

  const ReturnPolicyInfo({
    required this.title,
    this.subtitle,
    required this.details,
    required this.refundText,
    required this.isReturnable,
    required this.isExchangeOnly,
    required this.type,
    this.isOverridden = false,
  });

  /// Check whether a raw policy value represents "INHERIT" / "STORE_DEFAULT"
  static bool isInheritOrEmpty(dynamic raw) {
    if (raw == null) return true;
    if (raw is String) {
      final s = raw.trim().toLowerCase();
      if (s.isEmpty ||
          s == 'null' ||
          s == 'store_default' ||
          s == 'inherit' ||
          s == 'default' ||
          s == 'store_policy' ||
          s == 'use store default policy (inherit)' ||
          s == 'use_store_default') {
        return true;
      }
      // Check if it's a JSON string
      if (s.startsWith('{')) {
        try {
          final decoded = json.decode(raw);
          return isInheritOrEmpty(decoded);
        } catch (_) {}
      }
      return false;
    }
    if (raw is Map) {
      final t = (raw['type'] ?? raw['policy_type'] ?? raw['override_type'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (t == 'store_default' ||
          t == 'inherit' ||
          t == 'default' ||
          t == 'store_policy' ||
          t == 'use_store_default') {
        return true;
      }
      final title = raw['title']?.toString().trim().toLowerCase() ?? '';
      if (title == 'use store default policy (inherit)') {
        return true;
      }
      final details = raw['details']?.toString().trim() ?? '';
      // If type, details and title are all empty, it's considered empty/inherit
      if (t.isEmpty && details.isEmpty && title.isEmpty) {
        return true;
      }
      return false;
    }
    return false;
  }

  /// Parses any policy payload (Map, JSON String, String preset key, or custom text)
  static ReturnPolicyInfo fromRaw(dynamic raw, {bool isOverride = false}) {
    if (raw == null) {
      return defaultStorePolicy;
    }

    Map<String, dynamic>? map;
    String rawStr = '';

    if (raw is Map) {
      map = Map<String, dynamic>.from(raw);
    } else if (raw is String) {
      rawStr = raw.trim();
      if (rawStr.startsWith('{')) {
        try {
          final decoded = json.decode(rawStr);
          if (decoded is Map) {
            map = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      }
    }

    String type = '';
    String? title;
    String? subtitle;
    String? details;
    bool? allowReturns;
    bool? isExchangeOnly;

    if (map != null) {
      type = (map['type'] ?? map['policy_type'] ?? map['return_policy_type'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      title = map['title']?.toString().trim();
      subtitle = map['subtitle']?.toString().trim();
      details = map['details']?.toString().trim() ??
          map['description']?.toString().trim();
      if (map['allow_returns'] != null) {
        allowReturns = map['allow_returns'] == true ||
            map['allow_returns'].toString().toLowerCase() == 'true';
      }
      if (map['is_exchange_only'] != null) {
        isExchangeOnly = map['is_exchange_only'] == true ||
            map['is_exchange_only'].toString().toLowerCase() == 'true';
      }
      if (map['returnable'] != null) {
        allowReturns ??= map['returnable'] == true ||
            map['returnable'].toString().toLowerCase() == 'true';
      }
    } else if (rawStr.isNotEmpty) {
      final s = rawStr.toLowerCase();
      if (s == 'no_returns' || s == 'no_return' || s == 'no return' || s == 'no returns') {
        type = 'no_returns';
      } else if (s == 'exchange_only' || s == 'exchange only') {
        type = 'exchange_only';
      } else if (s.contains('7_day') || s.contains('7 day') || s.contains('7_days') || s.contains('7 days')) {
        type = '7_days_return';
      } else if (s.contains('damaged') || s.contains('wrong item')) {
        type = 'damaged_only';
      } else {
        type = 'custom';
        details = rawStr;
      }
    }

    // 1. Check No Returns Preset
    if (type == 'no_returns' ||
        type == 'no_return' ||
        (title != null && title.toLowerCase().contains('no return')) ||
        (details != null &&
            (details.toLowerCase().contains('no return') ||
                details.toLowerCase().contains('cannot be returned') ||
                details.toLowerCase().contains('non-returnable') ||
                details.toLowerCase().contains('not returnable') ||
                details.toLowerCase().contains('once sold'))) ||
        allowReturns == false) {
      return ReturnPolicyInfo(
        title: (title != null && title.isNotEmpty) ? title : 'No returns',
        subtitle: subtitle ?? 'Items cannot be returned or exchanged',
        details: (details != null && details.isNotEmpty)
            ? details
            : 'Once sold, items cannot be returned or exchanged. Please check your order carefully before confirming.',
        refundText:
            'While this item is non-returnable, if you receive a damaged, expired, or incorrect item, please notify the store within 24 hours of delivery with photos for resolution.',
        isReturnable: false,
        isExchangeOnly: false,
        type: 'no_returns',
        isOverridden: isOverride,
      );
    }

    // 2. Check Exchange Only Preset
    if (type == 'exchange_only' ||
        isExchangeOnly == true ||
        (title != null && title.toLowerCase().contains('exchange only')) ||
        (details != null && details.toLowerCase().contains('exchange only'))) {
      return ReturnPolicyInfo(
        title: (title != null && title.isNotEmpty) ? title : 'Exchange only',
        subtitle: subtitle ?? 'Exchange available within 3 days',
        details: (details != null && details.isNotEmpty)
            ? details
            : 'Items can be exchanged within 3 days if unused and in original packaging. Refunds are not available.',
        refundText:
            'Exchange Only: This item is eligible for replacement or exchange if reported unused in original condition. Direct cash or card refunds are not available.',
        isReturnable: true,
        isExchangeOnly: true,
        type: 'exchange_only',
        isOverridden: isOverride,
      );
    }

    // 3. Check Damaged Only Preset
    if (type == 'damaged_only' ||
        (title != null && title.toLowerCase().contains('damaged')) ||
        (details != null && details.toLowerCase().contains('damaged or incorrect'))) {
      return ReturnPolicyInfo(
        title: (title != null && title.isNotEmpty)
            ? title
            : 'Damaged or wrong items only',
        subtitle: subtitle ?? 'Report within 24 hours of delivery',
        details: (details != null && details.isNotEmpty)
            ? details
            : 'Returns are accepted only if the item is damaged or incorrect. Please report within 24 hours of delivery with a photo.',
        refundText:
            'Verification Required: If verified as damaged or incorrect, an immediate replacement or full refund to the original payment source will be processed.',
        isReturnable: true,
        isExchangeOnly: false,
        type: 'damaged_only',
        isOverridden: isOverride,
      );
    }

    // 4. Check 7 Days Return Preset
    if (type == '7_days_return' ||
        type == '7_days' ||
        type == '7_day_return' ||
        (title != null && title.toLowerCase().contains('7 day')) ||
        (details != null && details.toLowerCase().contains('7 day'))) {
      return ReturnPolicyInfo(
        title: (title != null && title.isNotEmpty)
            ? title
            : 'Return within 7 days',
        subtitle: subtitle ?? 'Easy 7-day return policy',
        details: (details != null && details.isNotEmpty)
            ? details
            : 'Items can be returned within 7 days of delivery if unused and in original packaging. Refund will be issued after inspection.',
        refundText:
            'Refund Method: Refund will be credited to your original payment method / UPI within 5-7 business days once the return is received and inspected.',
        isReturnable: true,
        isExchangeOnly: false,
        type: '7_days_return',
        isOverridden: isOverride,
      );
    }

    // 5. Custom / fallback with provided details
    final resolvedTitle = (title != null && title.isNotEmpty)
        ? title
        : 'Return & Refund Policy';
    final resolvedDetails = (details != null && details.isNotEmpty)
        ? details
        : 'Standard store return and refund guidelines apply.';
    final returnable = allowReturns ?? true;

    return ReturnPolicyInfo(
      title: resolvedTitle,
      subtitle: subtitle,
      details: resolvedDetails,
      refundText: returnable
          ? 'Refund will be credited to your original payment source or UPI after inspection upon return approval.'
          : 'Once sold, items cannot be returned or refunded unless received damaged or incorrect.',
      isReturnable: returnable,
      isExchangeOnly: isExchangeOnly ?? false,
      type: 'custom',
      isOverridden: isOverride,
    );
  }

  /// Default fallback store policy when shop has no return_policy configured.
  /// (Per store setting template default: "No returns")
  static const ReturnPolicyInfo defaultStorePolicy = ReturnPolicyInfo(
    title: 'No returns',
    subtitle: 'Store Default Policy',
    details:
        'Once sold, items cannot be returned or exchanged. Please check your order carefully before confirming.',
    refundText:
        'While items are non-returnable, if you receive a damaged, expired, or incorrect item, please notify the store within 24 hours of delivery for resolution.',
    isReturnable: false,
    isExchangeOnly: false,
    type: 'no_returns',
    isOverridden: false,
  );

  /// Resolves the effective return policy:
  /// 1. If product policy override is present and NOT inherit -> use product override.
  /// 2. Else if shop has returnPolicy -> use shop's return policy.
  /// 3. Else fallback to default store policy ("No returns" / store default).
  static ReturnPolicyInfo resolve({
    dynamic productPolicy,
    ApiProduct? product,
    CartSessionItem? cartItem,
    ApiOrderItem? orderItem,
    Shop? shop,
    dynamic shopPolicy,
  }) {
    // 1. Determine raw product policy
    dynamic rawProductPolicy = productPolicy;
    if (rawProductPolicy == null && product != null) {
      rawProductPolicy = product.returnPolicy;
    }
    if (rawProductPolicy == null && cartItem != null) {
      rawProductPolicy = cartItem.returnPolicy;
    }
    if (rawProductPolicy == null && orderItem != null) {
      rawProductPolicy = orderItem.returnPolicy;
    }

    // 2. Check if product has an active override (not inherit / not empty)
    if (!isInheritOrEmpty(rawProductPolicy)) {
      return fromRaw(rawProductPolicy, isOverride: true);
    }

    // 3. Otherwise inherit from Shop level policy
    dynamic rawShopPolicy = shopPolicy;
    if (rawShopPolicy == null && shop != null) {
      rawShopPolicy = shop.returnPolicy;
    }

    if (rawShopPolicy != null && !isInheritOrEmpty(rawShopPolicy)) {
      return fromRaw(rawShopPolicy, isOverride: false);
    }

    // 4. Default fallback
    return defaultStorePolicy;
  }
}
