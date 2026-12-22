// lib/models/shop_provider.dart
//
// Fetches and manages the list of shops from the ShopEmp service.
//

import 'package:flutter/foundation.dart';
import '../services/shop_service.dart';
import '../models/shop_model.dart';
import '../core/network/api_exceptions.dart';
import '../services/location_service.dart';

class ShopProvider extends ChangeNotifier {
  final ShopService _service;
  final LocationService _locationService = LocationService();

  List<Shop> _shops = [];
  bool _isLoading = false;
  String? _error;
  bool _hasFetched = false;
  
  String _selectedDeliveryType = 'INSTANT';
  String _locationMode = 'nearby'; // 'nearby' or 'all'
  double? _lastLat;
  double? _lastLng;

  ShopProvider(this._service);

  double? get lastLat => _lastLat;
  double? get lastLng => _lastLng;
  String get locationMode => _locationMode;

  List<Shop> get shops => _shops;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get hasFetched => _hasFetched;
  bool get hasShops => _shops.isNotEmpty;
  ShopService get service => _service;
  String get selectedDeliveryType => _selectedDeliveryType;

  void setLocationMode(String mode, {double? lat, double? lng}) {
    if (_locationMode != mode) {
      _locationMode = mode;
      fetchAllShops(force: true, lat: lat ?? _lastLat, lng: lng ?? _lastLng);
    }
  }

  void setDeliveryType(String type, {double? lat, double? lng}) {
    if (_selectedDeliveryType != type) {
      _selectedDeliveryType = type;
      fetchAllShops(force: true, lat: lat ?? _lastLat, lng: lng ?? _lastLng);
    }
  }

  // ── Fetch ─────────────────────────────────────────────────────────

  Future<void> fetchAllShops({bool force = false, double? lat, double? lng, String? deliveryType}) async {
    if (_hasFetched && !force && _error == null) return; // Skip if cached

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      double? finalLat = lat ?? _lastLat;
      double? finalLng = lng ?? _lastLng;

      if (finalLat == null || finalLng == null) {
        if (kDebugMode) print('ShopProvider: Fetching current location...');
        final position = await _locationService.getCurrentLocation();
        finalLat = position.latitude;
        finalLng = position.longitude;
      }

      _lastLat = finalLat;
      _lastLng = finalLng;

      if (kDebugMode) print('ShopProvider: Fetching all shops for ($finalLat, $finalLng)...');
      _shops = await _service.fetchAllShops(
        lat: finalLat,
        lng: finalLng,
        deliveryType: deliveryType ?? _selectedDeliveryType,
        locationMode: _locationMode,
      );
      if (kDebugMode) print('ShopProvider: Successfully fetched ${_shops.length} shops');
      _hasFetched = true;
    } on LocationPermissionException catch (e) {
      if (kDebugMode) print('ShopProvider: LocationPermissionException - ${e.message}');
      _error = e.message;
      _shops = [];
    } on LocationServiceDisabledException catch (e) {
      if (kDebugMode) print('ShopProvider: LocationServiceDisabledException - ${e.message}');
      _error = e.message;
      _shops = [];
    } on ApiException catch (e) {
      if (kDebugMode) print('ShopProvider: ApiException - ${e.message}');
      _error = e.message;
      _shops = [];
    } catch (e, stacktrace) {
      if (kDebugMode) print('ShopProvider: General Exception - $e\n$stacktrace');
      _error = 'Could not connect to server. Check your network and API config.';
      _shops = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Refresh ───────────────────────────────────────────────────────

  Future<void> refresh() => fetchAllShops(force: true);

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _shops = [];
    _hasFetched = false;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }
}
