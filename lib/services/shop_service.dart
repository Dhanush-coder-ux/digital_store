// lib/services/shop_service.dart
//
// HTTP layer for ShopEmp service — shops endpoints.
// Uses ApiClient for authenticated/standardized requests.
//

import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import 'api_config.dart';
import '../models/shop_model.dart';

class ShopService {
  final ApiClient _client;

  const ShopService(this._client);

  // ── Fetch My Shops ─────────────────────────────────────────────────

  /// Returns shops based on location using /digitalstore/shops
  Future<List<Shop>> fetchAllShops({
    double? lat,
    double? lng,
    String? deliveryType,
    String locationMode = 'nearby',
  }) async {
    final latitude = lat ?? 0.0;
    final longitude = lng ?? 0.0;

    final queryParams = {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'location_mode': locationMode,
    };

    if (deliveryType != null) {
      queryParams['delivery_type'] = deliveryType;
    }

    final body = await _client.get(
      ApiConfig.dsShops,
      queryParams: queryParams,
      requiresAuth: true
    );
    return _parseShopList(body);
  }

  // ── Fetch Shop By ID ───────────────────────────────────────────────

  Future<Shop> fetchShopById(String shopId) async {
    final body = await _client.get(ApiConfig.dsShopById(shopId), requiresAuth: true);
    return _parseSingleShop(body);
  }

  // ── Delivery Options ───────────────────────────────────────────────

  Future<List<ShopDeliveryOption>> fetchShopDeliveryOptions(String shopId) async {
    try {
      final body = await _client.get(
        ApiConfig.shopDeliveryOptions(shopId),
        requiresAuth: true,
      );
      if (body is Map<String, dynamic>) {
        final data = body['data'];
        if (data is List) {
          return data
              .whereType<Map<String, dynamic>>()
              .map((e) => ShopDeliveryOption.fromJson(e))
              .toList();
        }
      } else if (body is List) {
        return body
            .whereType<Map<String, dynamic>>()
            .map((e) => ShopDeliveryOption.fromJson(e))
            .toList();
      }
    } catch (e) {
      if (kDebugMode) print('ShopService: fetchShopDeliveryOptions error: $e');
    }
    return [];
  }

  // ── Announcements ──────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getShopAnnouncements(String shopId) async {
    final body = await _client.get(ApiConfig.shopAnnouncements(shopId), requiresAuth: true);
    List<Map<String, dynamic>> raw = [];
    if (body is List) {
      raw = body.whereType<Map<String, dynamic>>().toList();
    } else if (body is Map<String, dynamic>) {
      final data = body['announcements'] ?? body['data'] ?? body['items'];
      if (data is List) {
        raw = data.whereType<Map<String, dynamic>>().toList();
      }
    }
    return raw.map((a) {
      final copy = Map<String, dynamic>.from(a);
      if (copy['image_url'] != null) {
        copy['image_url'] = ApiConfig.resolveMediaUrl(copy['image_url'].toString());
      }
      return copy;
    }).toList();
  }

  // ── Parsers ────────────────────────────────────────────────────────

  List<Shop> _parseShopList(dynamic body) {
    if (kDebugMode) {
      print('ShopService: parseShopList received body of type ${body.runtimeType}');
      if (body is Map<String, dynamic>) {
        print('ShopService: body keys = ${body.keys.toList()}');
      }
    }
    if (body is List) {
      final parsedShops = body
          .whereType<Map<String, dynamic>>()
          .map((e) => Shop.fromJson(e))
          .toList();
          
      final Map<String, Shop> uniqueShops = {};
      for (var shop in parsedShops) {
        if (shop.id.isNotEmpty) {
          uniqueShops[shop.id] = shop;
        }
      }
      return uniqueShops.values.toList();
    }
    if (body is Map<String, dynamic>) {
      final data = body['data'] ?? body['datas'];
      if (data is List) {
        final parsedShops = data
            .whereType<Map<String, dynamic>>()
            .map((e) => Shop.fromJson(e))
            .toList();
            
        final Map<String, Shop> uniqueShops = {};
        for (var shop in parsedShops) {
          if (shop.id.isNotEmpty) {
            uniqueShops[shop.id] = shop;
          }
        }
        return uniqueShops.values.toList();
      }
      if (data is Map<String, dynamic>) return [Shop.fromJson(data)];
      if (body.containsKey('id')) return [Shop.fromJson(body)];
    }
    return [];
  }

  Shop _parseSingleShop(dynamic body) {
    if (body is Map<String, dynamic>) {
      final data = body['data'];
      if (data is Map<String, dynamic>) return Shop.fromJson(data);
      return Shop.fromJson(body);
    }
    throw Exception('Unexpected response format for shop.');
  }
}
