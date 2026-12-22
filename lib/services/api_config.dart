// lib/services/api_config.dart
//
// Central configuration for all backend service base URLs.
// All requests go through the API Gateway.
//

class ApiConfig {
  // Environment Configuration
  static const String environment = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'dev',
  );

  // Backend Gateway
  static String get gatewayBase {
    switch (environment) {
      case 'dev':
        return 'https://dev.gateway.inventq.in/api';

      case 'test-dev':
        return 'http://192.168.31.71:8080/api';

      case 'staging':
        return 'https://staging.gateway.inventq.in/api';

      case 'production':
        return 'https://gateway.inventq.in/api';

      default:
        throw UnsupportedError(
          'Unknown environment: $environment',
        );
    }
  }

  static String get baseIp =>
      Uri.tryParse(gatewayBase)?.host ?? '';

  /// Rewrites `localhost` / `127.0.0.1` media URLs (e.g. MinIO :9000) to `baseIp`
  /// so real mobile devices on LAN (`test-dev`) can load images from the host PC.
  static String resolveMediaUrl(String? rawUrl) {
    final trimmed = (rawUrl ?? '').trim();
    if (trimmed.isEmpty) return '';
    final parsed = Uri.tryParse(trimmed);
    if (parsed == null) return trimmed;
    final host = parsed.host.toLowerCase();
    final targetHost = baseIp;
    if ((host == 'localhost' || host == '127.0.0.1') &&
        targetHost.isNotEmpty &&
        targetHost != 'localhost' &&
        targetHost != '127.0.0.1') {
      return parsed.replace(host: targetHost).toString();
    }
    return trimmed;
  }

  // Deep Link Configuration
  static const String appDeepLinkDomain = 'shopiq.inventq.in';
  static const String appDeepLink = 'https://shopiq.inventq.in/callback';
  static const String appDeepLinkAuthCallback = 'https://shopiq.inventq.in/auth/callback';

  // Legal & Compliance URLs (Google Play Policy)
  static const String privacyPolicyUrl = 'https://shopiq.inventq.in/privacy-policy';
  static const String accountDeletionUrl = 'https://shopiq.inventq.in/account-deletion';
  static const String termsOfServiceUrl = 'https://shopiq.inventq.in/terms';

  // ═══════════════════════════════════════════════════════════════════
  // DIRECT AUTHENTICATION ENDPOINTS (Auth Service via Gateway /api/v1/auth)
  // ═══════════════════════════════════════════════════════════════════

  static String get _authBase => '$gatewayBase/v1/auth';

  /// GET /api/v1/auth/platforms/{platform}/config
  static String authPlatformConfig([String platform = 'shopiq']) =>
      '$_authBase/platforms/$platform/config';

  /// POST /api/v1/auth/signin
  static String get authSignIn => '$_authBase/signin';

  /// POST /api/v1/auth/signup
  static String get authSignUp => '$_authBase/signup';

  /// POST /api/v1/auth/otp/send
  static String get authSendOtp => '$_authBase/otp/send';

  /// POST /api/v1/auth/forgot-password
  static String get authForgotPassword => '$_authBase/forgot-password';

  /// POST /api/v1/auth/reset-password
  static String get authResetPassword => '$_authBase/reset-password';

  /// GET /api/v1/auth/me
  static String get authMe => '$_authBase/me';

  /// POST /api/v1/auth/refresh  body: {refresh_token}
  static String get authRefresh => '$_authBase/refresh';

  /// POST /api/v1/auth/revoke  body: {token}
  static String get authRevoke => '$gatewayBase/v1/auth/revoke';

  /// POST /api/v1/auth/account-deletion/request-otp
  static String get authDeleteAccountRequestOtp => '$gatewayBase/v1/auth/account-deletion/request-otp';

  /// POST /api/v1/auth/account-deletion/verify-otp
  static String get authDeleteAccountVerifyOtp => '$gatewayBase/v1/auth/account-deletion/verify-otp';

  // ═══════════════════════════════════════════════════════════════════
  // DIGITALSTORE USER ENDPOINTS (OpenAPI: DigiStore.json)
  // ═══════════════════════════════════════════════════════════════════

  static String get _dsBase => '$gatewayBase/v1/digitalstore';

  // ── Profile ─────────────────────────────────────────────────────

  /// POST /api/digitalstore/users/profile
  static String get profileCreate => '$_dsBase/users/profile';

  /// GET /api/digitalstore/users/profile/{user_id}
  static String profileGet(String userId) => '$_dsBase/users/profile/$userId';

  /// PUT /api/digitalstore/users/profile/{user_id}
  static String profileUpdate(String userId) => '$_dsBase/users/profile/$userId';

  /// DELETE /api/digitalstore/users/profile/{user_id}
  static String profileDelete(String userId) => '$_dsBase/users/profile/$userId';

  // ── Address ─────────────────────────────────────────────────────

  /// GET /api/digitalstore/users/{user_id}/address/{address_id}
  static String userAddress(String userId, String addressId) =>
      '$_dsBase/users/$userId/address/$addressId';

  /// POST /api/digitalstore/users/{user_id}/addresses (max 3 locations)
  static String userAddressAdd(String userId) =>
      '$_dsBase/users/$userId/addresses';

  // ── Search History ──────────────────────────────────────────────

  /// POST /api/digitalstore/users/search
  static String get searchHistoryAdd => '$_dsBase/users/search';

  /// GET /api/digitalstore/users/search/{user_id}?limit=&offset=
  static String searchHistoryGet(String userId) =>
      '$_dsBase/users/search/$userId';

  /// DELETE /api/digitalstore/users/search/{user_id}
  static String searchHistoryClear(String userId) =>
      '$_dsBase/users/search/$userId';

  // ── Favorite Products ───────────────────────────────────────────

  /// POST /api/digitalstore/users/favorites/product
  static String get favoriteProductAdd => '$_dsBase/users/favorites/product';

  /// DELETE /api/digitalstore/users/favorites/product/{user_id}/{product_id}
  static String favoriteProductRemove(String userId, String productId) =>
      '$_dsBase/users/favorites/product/$userId/$productId';

  /// GET /api/digitalstore/users/favorites/products/{user_id}?limit=&offset=
  static String favoriteProductsGet(String userId) =>
      '$_dsBase/users/favorites/products/$userId';

  // ── Favorite Shops ──────────────────────────────────────────────

  /// POST /api/digitalstore/users/favorites/shop
  static String get favoriteShopAdd => '$_dsBase/users/favorites/shop';

  /// DELETE /api/digitalstore/users/favorites/shop/{user_id}/{shop_id}
  static String favoriteShopRemove(String userId, String shopId) =>
      '$_dsBase/users/favorites/shop/$userId/$shopId';

  /// GET /api/digitalstore/users/favorites/shops/{user_id}?limit=&offset=
  static String favoriteShopsGet(String userId) =>
      '$_dsBase/users/favorites/shops/$userId';

  /// GET /api/digitalstore/shops/{shop_id}/followers?limit=&offset=
  static String shopFollowersGet(String shopId) =>
      '$_dsBase/shops/$shopId/followers';

  // ── Reviews ─────────────────────────────────────────────────────

  /// POST /api/digitalstore/users/reviews
  static String get reviewCreate => '$_dsBase/users/reviews';

  /// GET /api/digitalstore/users/reviews/shop/{shop_id}?limit=&offset=
  static String shopReviewsGet(String shopId) =>
      '$_dsBase/users/reviews/shop/$shopId';

  /// GET /api/digitalstore/users/reviews/shop/{shop_id}/summary
  static String shopReviewSummaryGet(String shopId) =>
      '$_dsBase/users/reviews/shop/$shopId/summary';

  /// GET /api/digitalstore/users/reviews/user/{user_id}?limit=&offset=
  static String userReviewsGet(String userId) =>
      '$_dsBase/users/reviews/user/$userId';

  // ── User Orders (DigitalStore) ──────────────────────────────────

  /// POST /api/digitalstore/users/orders
  static String get userOrderLink => '$_dsBase/users/orders';

  /// GET /api/digitalstore/users/orders/{user_id}?limit=&offset=
  static String userOrdersGet(String userId) =>
      '$_dsBase/users/orders/$userId';

  /// POST /api/digitalstore/users/orders/bulk  body: [order_id, ...]
  static String get userOrdersBulk => '$_dsBase/users/orders/bulk';

  // ═══════════════════════════════════════════════════════════════════
  // DIGITALSTORE AGGREGATED ENDPOINTS (Shops, Products, Orders, Cart)
  // ═══════════════════════════════════════════════════════════════════

  // ── Shops (aggregated) ──────────────────────────────────────────

  /// GET /api/digitalstore/shops?latitude=&longitude=&delivery_type=&limit=&offset=
  static String get dsShops => '$_dsBase/shops';

  /// GET /api/digitalstore/shops/{shop_id}
  static String dsShopById(String shopId) => '$_dsBase/shops/$shopId';

  // ── Products (aggregated) ───────────────────────────────────────

  /// GET /api/digitalstore/products?q=&limit=&offset=
  static String get dsProducts => '$_dsBase/products';

  /// GET /api/digitalstore/products/{shop_id}/{id}
  static String dsProductById(String shopId, String id) =>
      '$_dsBase/products/$shopId/$id';

  // ── Orders (aggregated) ─────────────────────────────────────────

  /// GET /api/digitalstore/orders/by/user/{user_id}?limit=&offset=
  static String dsOrdersByUser(String userId) =>
      '$_dsBase/orders/by/user/$userId';

  /// GET /api/digitalstore/orders/{shop_id}/{id}
  static String dsOrderById(String shopId, String id) =>
      '$_dsBase/orders/$shopId/$id';

  // ── Cart (aggregated) ───────────────────────────────────────────

  /// POST /api/digitalstore/cart/init
  static String get dsCartInit => '$_dsBase/cart/init';

  /// POST /api/digitalstore/cart/add
  static String get dsCartAdd => '$_dsBase/cart/add';

  /// POST /api/digitalstore/cart/remove
  static String get dsCartRemove => '$_dsBase/cart/remove';

  /// POST /api/digitalstore/cart/cancel
  static String get dsCartCancel => '$_dsBase/cart/cancel';

  /// GET /api/digitalstore/cart/{session_id}
  static String dsCartGet(String sessionId) => '$_dsBase/cart/$sessionId';

  // ═══════════════════════════════════════════════════════════════════
  // DIRECT GATEWAY ENDPOINTS (existing, kept for backward compat)
  // ═══════════════════════════════════════════════════════════════════

  // ── ShopEmp endpoints ──────────────────────────────────────────
  static String get allShops => '$gatewayBase/v1/shops';
  static String shopById(String shopId) => '$gatewayBase/v1/shops/$shopId';
  static String shopOperatingHours(String shopId) =>
      '$gatewayBase/v1/shops/$shopId/operating-hours';
  static String shopDeliveryOptions(String shopId) =>
      '$gatewayBase/v1/shops/$shopId/delivery';
  static String shopAnnouncements(String shopId) =>
      '$gatewayBase/v1/shops/$shopId/announcements';

  // ── Inventory / Products ───────────────────────────────────────
  static String productsByShop(String shopId) =>
      '$_dsBase/shops/$shopId/products';
  static String productById(String shopId, String productId) =>
      '$_dsBase/products/$shopId/$productId';

  // ── Cart endpoints (Order Service) ────────────────────────────
  static String get cartBase => '$gatewayBase/cart';
  static String get cartInit => '$cartBase/init';
  static String get cartAdd => '$cartBase/add';
  static String get cartRemove => '$cartBase/remove';
  static String get cartCancel => '$cartBase/cancel';
  static String cartGet(String sessionId) => '$cartBase/$sessionId';

  // ── Order endpoints ────────────────────────────────────────────
  static String get orderBase => '$_dsBase/orders';
  static String get orderCreate => orderBase;
  static String ordersByShop(String shopId) => '$orderBase/$shopId';
  static String get orderStatusUpdate => '$gatewayBase/v1/orders/status';
  static String get dsOrderStatusUpdate => '$_dsBase/orders/status';
  static String get dsOrderCancel => '$_dsBase/orders/cancel';

  // ── Customer endpoints ─────────────────────────────────────────
  static String get customerBase => '$gatewayBase/v1/customers';
  static String get customerCreate => customerBase;
  static String customerByShop(String shopId) => '$customerBase/by/shop/$shopId';

  // ── Return Request endpoints ───────────────────────────────────
  /// Primary Customer return request endpoint (Zero collision with /{shop_id}):
  static String get returnRequestCreate => '$gatewayBase/v1/orders/return-request';
  static String get returnRequestCreateReturns => '$gatewayBase/v1/returns/request';
  static String get returnRequestCreateAlt => '$gatewayBase/v1/returns/requests';
  static String get returnRequestCreateOrders => '$gatewayBase/v1/orders/return-request';
  static String get returnRequestCreateOrdersDirect => '$gatewayBase/v1/orders/returns/request';

  /// Direct user return requests endpoints (aggregated & fast)
  static String returnRequestsByUser(String userId) =>
      '$_dsBase/orders/return-requests/by/user/$userId';
  static String orderReturnRequestsByUser(String userId) =>
      '$gatewayBase/v1/orders/return-requests/by/user/$userId';
  static String returnsByUser(String userId) =>
      '$gatewayBase/v1/returns/requests/user/$userId';

  /// GET /api/v1/orders/return-requests/{shop_id}?order_id={order_id} (Fetch return requests for an order)
  static String returnRequestsByOrder(String orderId, {String? shopId}) {
    final sId = (shopId != null && shopId.trim().isNotEmpty) ? shopId.trim() : 'ALL';
    return '$gatewayBase/v1/orders/return-requests/$sId?order_id=$orderId';
  }

  /// Alternative direct order returns route: GET /api/v1/returns/requests/order/{order_id}
  static String returnRequestsByOrderDirect(String orderId) =>
      '$gatewayBase/v1/returns/requests/order/$orderId';

  /// GET /api/v1/orders/return-requests/{shop_id} (Fetch return requests for a shop)
  static String returnRequestsByShop(String shopId) =>
      '$gatewayBase/v1/orders/return-requests/$shopId';

  /// GET /api/v1/returns/requests/detail/{request_id} (Fetch return request detail)
  static String returnRequestDetail(String requestId) =>
      '$gatewayBase/v1/returns/requests/detail/$requestId';

  /// PATCH /api/v1/orders/return-requests/{request_id}/status
  static String returnRequestUpdateStatus(String requestId) =>
      '$gatewayBase/v1/orders/return-requests/$requestId/status';

  // ═══════════════════════════════════════════════════════════════════
  // NOTIFICATIONS SERVICE (via API Gateway -> /v1/notifications)
  // ═══════════════════════════════════════════════════════════════════

  /// GET /api/v1/notifications/?user_id={userId}&limit=100
  static String get notificationsList => '$gatewayBase/v1/notifications/';

  /// PATCH /api/v1/notifications/{id}/read
  static String notificationMarkRead(String notificationId) =>
      '$gatewayBase/v1/notifications/$notificationId/read';

  /// PATCH /api/v1/notifications/read-all
  static String get notificationsMarkAllRead => '$gatewayBase/v1/notifications/read-all';

  /// DELETE /api/v1/notifications/{id}
  static String notificationDelete(String notificationId) =>
      '$gatewayBase/v1/notifications/$notificationId';

  /// DELETE /api/v1/notifications/clear-all
  static String get notificationsClearAll => '$gatewayBase/v1/notifications/clear-all';

  /// WS /api/v1/notifications/ws/{userId}
  static String notificationsWs(String userId) {
    final wsBase = gatewayBase
        .replaceFirst('https://', 'wss://')
        .replaceFirst('http://', 'ws://');
    return '$wsBase/v1/notifications/ws/$userId';
  }
}
