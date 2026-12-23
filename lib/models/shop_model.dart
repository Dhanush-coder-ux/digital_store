// lib/models/shop_model.dart
//
// Shop model matching the ShopEmp service response schema.
//

import '../services/api_config.dart';

class Shop {
  final String id;
  final String name;
  final String? description;
  final String? tagline;
  final List<String> categories;
  final String? logoUrl;
  final String? bannerUrl;
  final Map<String, dynamic>? address;
  final Map<String, dynamic>? businessInfos;
  final Map<String, dynamic>? additionalInfos;
  final bool visibleOnline;
  final List<Map<String, dynamic>> operatingHours;
  final List<Map<String, dynamic>> deliveryOptions;
  final List<Map<String, dynamic>> announcements;
  final String? createdAt;
  final String? updatedAt;
  final double? distance;
  final double? rating;
  final int? reviewCount;
  final dynamic returnPolicyData;
  final bool? rawVacationMode;
  final String? rawVacationMessage;
  final String? rawExpectedResumeDate;
  final bool? rawIsVerified;

  const Shop({
    required this.id,
    required this.name,
    this.description,
    this.tagline,
    required this.categories,
    this.logoUrl,
    this.bannerUrl,
    this.address,
    this.businessInfos,
    this.additionalInfos,
    this.visibleOnline = false,
    this.operatingHours = const [],
    this.deliveryOptions = const [],
    this.announcements = const [],
    this.createdAt,
    this.updatedAt,
    this.distance,
    this.rating,
    this.reviewCount,
    this.returnPolicyData,
    this.rawVacationMode,
    this.rawVacationMessage,
    this.rawExpectedResumeDate,
    this.rawIsVerified,
  });

  factory Shop.fromJson(Map<String, dynamic> json) {
    List<String> parseCategories(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) return raw.map((e) => e.toString()).toList();
      return [];
    }

    List<Map<String, dynamic>> parseListOfMaps(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) {
        return raw
            .whereType<Map<String, dynamic>>()
            .toList();
      }
      return [];
    }

    final addInfos = json['additional_infos'] is Map<String, dynamic>
        ? json['additional_infos'] as Map<String, dynamic>
        : (json['datas'] is Map<String, dynamic> ? json['datas'] as Map<String, dynamic> : null);
    final busInfos = json['business_infos'] is Map<String, dynamic>
        ? json['business_infos'] as Map<String, dynamic>
        : null;

    // Vacation Mode extraction
    bool? parsedVacationMode;
    if (json['vacation_mode'] is bool) {
      parsedVacationMode = json['vacation_mode'] as bool;
    } else if (json['is_vacation_mode'] is bool) {
      parsedVacationMode = json['is_vacation_mode'] as bool;
    } else if (json['is_on_vacation'] is bool) {
      parsedVacationMode = json['is_on_vacation'] as bool;
    } else if (json['vacation_infos'] is Map) {
      final v = json['vacation_infos'] as Map;
      if (v['enabled'] is bool) {
        parsedVacationMode = v['enabled'] as bool;
      } else if (v['vacation_mode'] is bool) {
        parsedVacationMode = v['vacation_mode'] as bool;
      }
    }
    if (parsedVacationMode == null && addInfos != null) {
      if (addInfos['vacation_mode'] is bool) {
        parsedVacationMode = addInfos['vacation_mode'] as bool;
      } else if (addInfos['is_vacation_mode'] is bool) {
        parsedVacationMode = addInfos['is_vacation_mode'] as bool;
      } else if (addInfos['vacation_infos'] is Map) {
        final v = addInfos['vacation_infos'] as Map;
        if (v['enabled'] is bool) parsedVacationMode = v['enabled'] as bool;
      }
    }
    if (parsedVacationMode == null && busInfos != null) {
      if (busInfos['vacation_mode'] is bool) {
        parsedVacationMode = busInfos['vacation_mode'] as bool;
      } else if (busInfos['vacation_infos'] is Map) {
        final v = busInfos['vacation_infos'] as Map;
        if (v['enabled'] is bool) parsedVacationMode = v['enabled'] as bool;
      }
    }

    // Vacation Message extraction
    String? parsedVacationMsg = json['vacation_message']?.toString() ??
        json['vacation_notice']?.toString();
    if ((parsedVacationMsg == null || parsedVacationMsg.isEmpty) && json['vacation_infos'] is Map) {
      parsedVacationMsg = (json['vacation_infos'] as Map)['message']?.toString();
    }
    if ((parsedVacationMsg == null || parsedVacationMsg.isEmpty) && addInfos != null) {
      parsedVacationMsg = addInfos['vacation_message']?.toString() ??
          addInfos['vacation_notice']?.toString();
      if ((parsedVacationMsg == null || parsedVacationMsg.isEmpty) && addInfos['vacation_infos'] is Map) {
        parsedVacationMsg = (addInfos['vacation_infos'] as Map)['message']?.toString();
      }
    }
    if ((parsedVacationMsg == null || parsedVacationMsg.isEmpty) && busInfos != null) {
      parsedVacationMsg = busInfos['vacation_message']?.toString();
      if ((parsedVacationMsg == null || parsedVacationMsg.isEmpty) && busInfos['vacation_infos'] is Map) {
        parsedVacationMsg = (busInfos['vacation_infos'] as Map)['message']?.toString();
      }
    }

    // Vacation Resume Date extraction
    String? parsedResumeDate = json['vacation_resume_date']?.toString() ??
        json['expected_resume_date']?.toString() ??
        json['resume_date']?.toString();
    if ((parsedResumeDate == null || parsedResumeDate.isEmpty) && json['vacation_infos'] is Map) {
      final v = json['vacation_infos'] as Map;
      parsedResumeDate = v['resume_date']?.toString() ?? v['expected_resume_date']?.toString();
    }
    if ((parsedResumeDate == null || parsedResumeDate.isEmpty) && addInfos != null) {
      parsedResumeDate = addInfos['vacation_resume_date']?.toString() ??
          addInfos['expected_resume_date']?.toString() ??
          addInfos['resume_date']?.toString();
      if ((parsedResumeDate == null || parsedResumeDate.isEmpty) && addInfos['vacation_infos'] is Map) {
        final v = addInfos['vacation_infos'] as Map;
        parsedResumeDate = v['resume_date']?.toString() ?? v['expected_resume_date']?.toString();
      }
    }
    if ((parsedResumeDate == null || parsedResumeDate.isEmpty) && busInfos != null) {
      parsedResumeDate = busInfos['vacation_resume_date']?.toString() ??
          busInfos['expected_resume_date']?.toString() ??
          busInfos['resume_date']?.toString();
      if ((parsedResumeDate == null || parsedResumeDate.isEmpty) && busInfos['vacation_infos'] is Map) {
        final v = busInfos['vacation_infos'] as Map;
        parsedResumeDate = v['resume_date']?.toString() ?? v['expected_resume_date']?.toString();
      }
    }

    // Verified Status extraction
    bool? parsedVerified;
    if (json['has_verified_badge'] is bool) {
      parsedVerified = json['has_verified_badge'] as bool;
    } else if (json['is_verified'] is bool) {
      parsedVerified = json['is_verified'] as bool;
    } else if (json['isVerified'] is bool) {
      parsedVerified = json['isVerified'] as bool;
    } else if (json['verified'] is bool) {
      parsedVerified = json['verified'] as bool;
    } else if (json['verification_status'] != null) {
      parsedVerified = json['verification_status'].toString().toLowerCase() == 'verified';
    }
    if (parsedVerified == null && addInfos != null) {
      if (addInfos['is_verified'] is bool) {
        parsedVerified = addInfos['is_verified'] as bool;
      } else if (addInfos['verified'] is bool) {
        parsedVerified = addInfos['verified'] as bool;
      } else if (addInfos['verification_status'] != null) {
        parsedVerified = addInfos['verification_status'].toString().toLowerCase() == 'verified';
      }
    }
    if (parsedVerified == null && busInfos != null) {
      if (busInfos['is_verified'] is bool) {
        parsedVerified = busInfos['is_verified'] as bool;
      } else if (busInfos['verified'] is bool) {
        parsedVerified = busInfos['verified'] as bool;
      } else if (busInfos['verification_status'] != null) {
        parsedVerified = busInfos['verification_status'].toString().toLowerCase() == 'verified';
      }
    }

    return Shop(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Shop',
      description: json['description']?.toString(),
      tagline: json['tagline']?.toString(),
      categories: parseCategories(json['categories']),
      logoUrl: json['logo_url'] != null ? ApiConfig.resolveMediaUrl(json['logo_url'].toString()) : null,
      bannerUrl: json['banner_url'] != null ? ApiConfig.resolveMediaUrl(json['banner_url'].toString()) : null,
      address: {
        if (json['address'] is Map<String, dynamic>) ...json['address'] as Map<String, dynamic>,
        if (json['address'] is String) 'address': json['address'],
        if (json['latitude'] != null && json['longitude'] != null &&
            !(double.tryParse(json['latitude'].toString()) == 0 &&
              double.tryParse(json['longitude'].toString()) == 0)) ...{
          'latitude': json['latitude'], 'longitude': json['longitude'],
        },
      },
      businessInfos: busInfos,
      additionalInfos: addInfos,
      visibleOnline: json['visible_online'] == true,
      operatingHours: parseListOfMaps(json['operating_hours']),
      deliveryOptions: parseListOfMaps(json['delivery_options']),
      announcements: parseListOfMaps(json['announcements']),
      createdAt: json['created_at']?.toString(),
      updatedAt: json['updated_at']?.toString(),
      distance: json['distance'] != null
          ? double.tryParse(json['distance'].toString())
          : (json['distance_km'] != null ? double.tryParse(json['distance_km'].toString()) : null),
      rating: json['rating'] != null
          ? double.tryParse(json['rating'].toString())
          : (json['avg_rating'] != null ? double.tryParse(json['avg_rating'].toString()) : null),
      reviewCount: json['review_count'] != null
          ? int.tryParse(json['review_count'].toString())
          : (json['reviews_count'] != null ? int.tryParse(json['reviews_count'].toString()) : null),
      returnPolicyData: json['return_policy'] ??
          json['refund_policy'] ??
          json['cancellation_policy'] ??
          (addInfos != null
              ? (addInfos['return_policy'] ?? addInfos['refund_policy'])
              : null) ??
          (busInfos != null
              ? (busInfos['return_policy'] ?? busInfos['refund_policy'])
              : null),
      rawVacationMode: parsedVacationMode,
      rawVacationMessage: parsedVacationMsg,
      rawExpectedResumeDate: parsedResumeDate,
      rawIsVerified: parsedVerified,
    );
  }

  /// Convenience getter: city from address map
  String get city {
    if (address == null) return '';
    return address!['city']?.toString() ??
        address!['area']?.toString() ??
        '';
  }

  /// Convenience getter: short display address
  String get displayAddress {
    if (address == null) return '';
    final parts = [
      address!['street']?.toString(),
      address!['area']?.toString(),
      address!['city']?.toString(),
    ].where((p) => p != null && p.isNotEmpty).toList();
    return parts.join(', ');
  }

  /// Convenience getter: Return Policy
  dynamic get returnPolicy {
    if (returnPolicyData != null) return returnPolicyData;
    if (additionalInfos != null) {
      if (additionalInfos!['return_policy'] != null) return additionalInfos!['return_policy'];
      if (additionalInfos!['refund_policy'] != null) return additionalInfos!['refund_policy'];
    }
    if (businessInfos != null) {
      if (businessInfos!['return_policy'] != null) return businessInfos!['return_policy'];
      if (businessInfos!['refund_policy'] != null) return businessInfos!['refund_policy'];
    }
    return null;
  }

  /// Convenience getter: Delivery Info Message
  String? get deliveryInfoMessage {
    if (additionalInfos == null) return null;
    return additionalInfos!['delivery_info_message']?.toString();
  }

  /// GST Registration status
  bool get isGstRegistered {
    final gstInfos = businessInfos?['gst_infos'];
    if (gstInfos is Map) {
      if (gstInfos['registered'] == true) return true;
      final num = gstInfos['number']?.toString();
      if (num != null && num.trim().isNotEmpty) return true;
    }
    return false;
  }

  /// GST Number if available
  String? get gstNumber {
    final gstInfos = businessInfos?['gst_infos'];
    if (gstInfos is Map) {
      return gstInfos['number']?.toString();
    }
    return null;
  }

  /// Active store-wide discount percentage if configured on shop level
  double get storeDiscountPercent {
    // 1. Check additional_infos
    if (additionalInfos != null) {
      if (additionalInfos!['discount_percent'] != null) {
        final val = double.tryParse(additionalInfos!['discount_percent'].toString());
        if (val != null && val > 0) return val;
      }
      if (additionalInfos!['store_discount'] != null) {
        final val = double.tryParse(additionalInfos!['store_discount'].toString());
        if (val != null && val > 0) return val;
      }
      if (additionalInfos!['discount'] != null) {
        final val = double.tryParse(additionalInfos!['discount'].toString().replaceAll(RegExp(r'[^0-9.]'), ''));
        if (val != null && val > 0) return val;
      }
    }
    // 2. Check business_infos
    if (businessInfos != null) {
      if (businessInfos!['discount_percent'] != null) {
        final val = double.tryParse(businessInfos!['discount_percent'].toString());
        if (val != null && val > 0) return val;
      }
      if (businessInfos!['store_discount'] != null) {
        final val = double.tryParse(businessInfos!['store_discount'].toString());
        if (val != null && val > 0) return val;
      }
    }
    // 3. Check announcements for active store discount / promo
    for (final ann in announcements) {
      if (ann['discount_percent'] != null) {
        final val = double.tryParse(ann['discount_percent'].toString());
        if (val != null && val > 0) return val;
      }
      if (ann['discount'] != null) {
        final val = double.tryParse(ann['discount'].toString().replaceAll(RegExp(r'[^0-9.]'), ''));
        if (val != null && val > 0) return val;
      }
      final msg = ann['message']?.toString() ?? ann['title']?.toString() ?? '';
      final match = RegExp(r'(\d+(?:\.\d+)?)\s*%\s*OFF', caseSensitive: false).firstMatch(msg);
      if (match != null) {
        final val = double.tryParse(match.group(1)!);
        if (val != null && val > 0) return val;
      }
    }
    return 0.0;
  }

  /// Whether shop has an active store-wide discount
  bool get hasStoreDiscount => storeDiscountPercent > 0;

  /// Whether there's a delivery option configured
  bool get hasDelivery => parsedDeliveryOptions.any((o) => o.enabled && !o.isPickup);

  /// Parsed delivery options configured for this shop
  List<ShopDeliveryOption> get parsedDeliveryOptions {
    if (deliveryOptions.isEmpty) return [];
    return deliveryOptions
        .map((e) => ShopDeliveryOption.fromJson(e))
        .toList();
  }

  /// Minimum delivery charge (or 0)
  double get minDeliveryCharge {
    final opts = parsedDeliveryOptions.where((o) => o.enabled && !o.isPickup).toList();
    if (opts.isEmpty) return 0.0;
    double min = double.infinity;
    for (final opt in opts) {
      if (opt.deliveryCharge < min) min = opt.deliveryCharge;
    }
    return min == double.infinity ? 0.0 : min;
  }

  /// Whether the merchant has vacation mode enabled
  bool get isVacationMode {
    if (rawVacationMode != null) return rawVacationMode!;
    if (additionalInfos != null) {
      if (additionalInfos!['vacation_mode'] == true) return true;
      final vInfos = additionalInfos!['vacation_infos'];
      if (vInfos is Map && (vInfos['enabled'] == true || vInfos['vacation_mode'] == true)) return true;
    }
    if (businessInfos != null) {
      if (businessInfos!['vacation_mode'] == true) return true;
      final vInfos = businessInfos!['vacation_infos'];
      if (vInfos is Map && (vInfos['enabled'] == true || vInfos['vacation_mode'] == true)) return true;
    }
    return false;
  }

  /// Custom notice message during vacation
  String? get vacationMessage {
    if (rawVacationMessage != null && rawVacationMessage!.trim().isNotEmpty) {
      return rawVacationMessage!.trim();
    }
    if (additionalInfos != null) {
      final msg = additionalInfos!['vacation_message']?.toString();
      if (msg != null && msg.trim().isNotEmpty) return msg.trim();
      final vInfos = additionalInfos!['vacation_infos'];
      if (vInfos is Map && vInfos['message'] != null && vInfos['message'].toString().trim().isNotEmpty) {
        return vInfos['message'].toString().trim();
      }
    }
    if (businessInfos != null) {
      final msg = businessInfos!['vacation_message']?.toString();
      if (msg != null && msg.trim().isNotEmpty) return msg.trim();
      final vInfos = businessInfos!['vacation_infos'];
      if (vInfos is Map && vInfos['message'] != null && vInfos['message'].toString().trim().isNotEmpty) {
        return vInfos['message'].toString().trim();
      }
    }
    return null;
  }

  /// Expected date when shop will resume taking orders
  String? get expectedResumeDate {
    if (rawExpectedResumeDate != null && rawExpectedResumeDate!.trim().isNotEmpty) {
      return rawExpectedResumeDate!.trim();
    }
    if (additionalInfos != null) {
      final d = additionalInfos!['vacation_resume_date']?.toString() ??
          additionalInfos!['expected_resume_date']?.toString() ??
          additionalInfos!['resume_date']?.toString();
      if (d != null && d.trim().isNotEmpty) return d.trim();
      final vInfos = additionalInfos!['vacation_infos'];
      if (vInfos is Map) {
        final vd = vInfos['resume_date']?.toString() ?? vInfos['expected_resume_date']?.toString();
        if (vd != null && vd.trim().isNotEmpty) return vd.trim();
      }
    }
    if (businessInfos != null) {
      final d = businessInfos!['vacation_resume_date']?.toString() ??
          businessInfos!['expected_resume_date']?.toString() ??
          businessInfos!['resume_date']?.toString();
      if (d != null && d.trim().isNotEmpty) return d.trim();
      final vInfos = businessInfos!['vacation_infos'];
      if (vInfos is Map) {
        final vd = vInfos['resume_date']?.toString() ?? vInfos['expected_resume_date']?.toString();
        if (vd != null && vd.trim().isNotEmpty) return vd.trim();
      }
    }
    return null;
  }

  /// Whether the shop is a verified merchant
  bool get isVerified {
    if (rawIsVerified != null) return rawIsVerified!;
    if (additionalInfos != null) {
      if (additionalInfos!['is_verified'] == true ||
          additionalInfos!['isVerified'] == true ||
          additionalInfos!['verified'] == true) {
        return true;
      }
      if (additionalInfos!['verification_status']?.toString().toLowerCase() == 'verified') {
        return true;
      }
    }
    if (businessInfos != null) {
      if (businessInfos!['is_verified'] == true ||
          businessInfos!['isVerified'] == true ||
          businessInfos!['verified'] == true) {
        return true;
      }
      if (businessInfos!['verification_status']?.toString().toLowerCase() == 'verified') {
        return true;
      }
    }
    return false;
  }

  /// Whether shop is currently open and accepting orders (in user's local timezone)
  bool get isOpen {
    if (isVacationMode) return false;
    if (!visibleOnline) return false;
    if (operatingHours.isEmpty) return true;

    const weekdays = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    final now = DateTime.now();
    final todayName = weekdays[now.weekday - 1];
    Map<String, dynamic>? todaySched;
    for (final h in operatingHours) {
      final d = (h['day'] ?? h['day_of_week'] ?? '').toString().trim().toLowerCase();
      if (d == todayName || d.startsWith(todayName.substring(0, 3))) {
        todaySched = h;
        break;
      }
    }
    if (todaySched == null) return true;
    if (todaySched['is_closed'] == true || todaySched['is_open'] == false) {
      return false;
    }

    int? parseMinutes(dynamic raw) {
      if (raw == null) return null;
      final s = raw.toString().trim().toUpperCase();
      if (s.isEmpty) return null;
      final isPm = s.endsWith('PM');
      final isAm = s.endsWith('AM');
      final cleaned = s.replaceAll(RegExp(r'\s*(AM|PM)$'), '').trim();
      final parts = cleaned.split(':');
      if (parts.length < 2) return null;
      var hour = int.tryParse(parts[0].trim());
      final minute = int.tryParse(parts[1].trim());
      if (hour == null || minute == null) return null;
      if (isPm && hour < 12) hour += 12;
      if (isAm && hour == 12) hour = 0;
      return hour * 60 + minute;
    }

    final openMins = parseMinutes(todaySched['open_time'] ?? todaySched['open']);
    final closeMins = parseMinutes(todaySched['close_time'] ?? todaySched['close']);
    if (openMins == null || closeMins == null) return true;

    final nowMins = now.hour * 60 + now.minute;
    if (closeMins >= openMins) {
      return nowMins >= openMins && nowMins <= closeMins;
    }
    return nowMins >= openMins || nowMins <= closeMins;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'tagline': tagline,
        'categories': categories,
        'logo_url': logoUrl,
        'banner_url': bannerUrl,
        'address': address,
        'business_infos': businessInfos,
        'additional_infos': additionalInfos,
        'visible_online': visibleOnline,
        'operating_hours': operatingHours,
        'delivery_options': deliveryOptions,
        'announcements': announcements,
        'created_at': createdAt,
        'updated_at': updatedAt,
        'distance': distance,
        if (rating != null) 'rating': rating,
        if (reviewCount != null) 'review_count': reviewCount,
        'vacation_mode': isVacationMode,
        if (vacationMessage != null) 'vacation_message': vacationMessage,
        if (expectedResumeDate != null) 'vacation_resume_date': expectedResumeDate,
        'is_verified': isVerified,
      };
}

/// Calculation outcome for an order's delivery fee
class DeliveryCalculationResult {
  final double fee;
  final bool isFree;
  final bool isFreeThresholdReached;
  final double freeThreshold;
  final double amountNeededForFree;
  final bool isMinOrderReached;
  final double minOrderAmount;
  final double? distance;
  final bool isDistanceBased;
  final double originalFee;
  final String description;

  const DeliveryCalculationResult({
    required this.fee,
    required this.isFree,
    this.isFreeThresholdReached = false,
    this.freeThreshold = 0.0,
    this.amountNeededForFree = 0.0,
    this.isMinOrderReached = true,
    this.minOrderAmount = 0.0,
    this.distance,
    this.isDistanceBased = false,
    this.originalFee = 0.0,
    required this.description,
  });
}

/// Rich delivery option model matching backend delivery configurations
class ShopDeliveryOption {
  final int? id;
  final String type;
  final String title;
  final String subtitle;
  final String speed;
  final String badge;
  final bool enabled;
  final String pricingModel; // 'FLAT' or 'DISTANCE_TIERED'
  final double deliveryCharge;
  final double chargePerKm;
  final double baseDistance;
  final double extraDistanceStep;
  final double freeShippingAmount;
  final double minOrderAmount;
  final double radius;
  final String deliveryBy;
  final Map<String, dynamic> raw;

  const ShopDeliveryOption({
    this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.speed,
    required this.badge,
    this.enabled = true,
    this.pricingModel = 'FLAT',
    this.deliveryCharge = 0.0,
    this.chargePerKm = 0.0,
    this.baseDistance = 0.0,
    this.extraDistanceStep = 1.0,
    this.freeShippingAmount = 0.0,
    this.minOrderAmount = 0.0,
    this.radius = 0.0,
    this.deliveryBy = 'PARTNERS',
    this.raw = const {},
  });

  bool get isPickup {
    final t = type.toUpperCase();
    return t.contains('PICKUP') || t == 'STORE_PICKUP' || t == 'PICKUP_ONLY';
  }

  bool get isInstant {
    final t = type.toUpperCase();
    return t.contains('INSTANT') || t.contains('EXPRESS');
  }

  bool get isNationwide {
    final t = type.toUpperCase();
    return t.contains('NATIONWIDE');
  }

  bool get isStandard {
    return !isPickup && !isInstant && !isNationwide;
  }

  bool get isDistanceTiered {
    final p = pricingModel.toUpperCase();
    return p == 'DISTANCE_TIERED' || p == 'DISTANCE' || p == 'DISTANCE_BASED';
  }

  DeliveryCalculationResult calculate({
    required double subtotal,
    double? distance,
  }) {
    if (isPickup) {
      return const DeliveryCalculationResult(
        fee: 0.0,
        isFree: true,
        originalFee: 0.0,
        description: 'Store Pickup — Collect in person for free',
      );
    }

    double computedFee = deliveryCharge;
    bool distanceApplied = false;

    if (isDistanceTiered) {
      distanceApplied = true;
      if (distance != null && distance > 0) {
        if (distance > baseDistance) {
          final double extraKm = distance - baseDistance;
          final double step = extraDistanceStep > 0 ? extraDistanceStep : 1.0;
          final int steps = ((extraKm - 1e-9) / step).ceil();
          final double extraCharge = steps * (chargePerKm > 0 ? chargePerKm : 0.0);
          computedFee = deliveryCharge + extraCharge;
        } else {
          computedFee = deliveryCharge;
        }
      } else {
        computedFee = deliveryCharge;
      }
    }

    final double original = computedFee;
    bool freeUnlocked = false;
    double neededForFree = 0.0;

    if (freeShippingAmount > 0) {
      if (subtotal >= freeShippingAmount) {
        freeUnlocked = true;
        computedFee = 0.0;
      } else {
        neededForFree = freeShippingAmount - subtotal;
      }
    }

    final bool isFree = computedFee <= 0;
    final bool minOrderOk = minOrderAmount <= 0 || subtotal >= minOrderAmount;

    String desc;
    if (freeUnlocked) {
      desc = 'Free delivery unlocked on orders ≥ ₹${freeShippingAmount.toStringAsFixed(0)}!';
    } else if (isDistanceTiered && distance != null && distance > 0) {
      if (distance > baseDistance) {
        desc = 'Base ₹${deliveryCharge.toStringAsFixed(0)} (first ${baseDistance.toString()} km) + ₹${(computedFee - deliveryCharge).toStringAsFixed(0)} for ${distance.toStringAsFixed(1)} km';
      } else {
        desc = 'Base rate ₹${deliveryCharge.toStringAsFixed(0)} (within ${baseDistance.toString()} km)';
      }
    } else if (isDistanceTiered) {
      desc = 'Base rate ₹${deliveryCharge.toStringAsFixed(0)} (distance-based)';
    } else {
      desc = computedFee > 0
          ? 'Flat delivery rate'
          : 'Free delivery on all orders';
    }

    return DeliveryCalculationResult(
      fee: computedFee,
      isFree: isFree,
      isFreeThresholdReached: freeUnlocked,
      freeThreshold: freeShippingAmount,
      amountNeededForFree: neededForFree,
      isMinOrderReached: minOrderOk,
      minOrderAmount: minOrderAmount,
      distance: distance,
      isDistanceBased: distanceApplied,
      originalFee: original,
      description: desc,
    );
  }

  factory ShopDeliveryOption.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic val, [double def = 0.0]) {
      if (val == null) return def;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      return double.tryParse(val.toString()) ?? def;
    }

    final int? optId = json['id'] is int
        ? json['id'] as int
        : (json['id'] != null ? int.tryParse(json['id'].toString()) : null);

    final String rawType = (json['type'] ?? json['key'] ?? 'STANDARD').toString().toUpperCase();

    String title;
    String subtitle;
    String badge;
    String defaultSpeed;

    if (rawType.contains('PICKUP')) {
      title = json['title']?.toString() ?? 'Store Pickup';
      subtitle = json['subtitle']?.toString() ?? 'Pick up your items directly at the store';
      badge = 'Pickup';
      defaultSpeed = 'Same Day';
    } else if (rawType.contains('INSTANT') || rawType.contains('EXPRESS')) {
      title = json['title']?.toString() ?? 'Instant Delivery';
      subtitle = json['subtitle']?.toString() ?? 'Fast priority delivery for urgent orders';
      badge = 'Instant';
      defaultSpeed = 'Within 12 Hours';
    } else if (rawType.contains('NATIONWIDE')) {
      title = json['title']?.toString() ?? 'Nationwide Delivery';
      subtitle = json['subtitle']?.toString() ?? 'Delivered across the country with shipping partners';
      badge = 'Nationwide';
      defaultSpeed = '5–7 Business Days';
    } else {
      title = json['title']?.toString() ?? 'Standard Delivery';
      subtitle = json['subtitle']?.toString() ?? 'Standard door delivery for regular orders';
      badge = 'Standard';
      defaultSpeed = '2–3 Business Days';
    }

    final speed = (json['speed'] != null && json['speed'].toString().trim().isNotEmpty)
        ? json['speed'].toString().trim()
        : defaultSpeed;

    final charge = parseDouble(json['delivery_charge'] ?? json['deliveryCharge'] ?? json['base_charge'] ?? json['charge'] ?? 0.0);
    final chargeKm = parseDouble(json['charge_per_km'] ?? json['chargePerKm'] ?? 0.0);
    final baseDist = parseDouble(json['base_distance'] ?? json['baseDistance'] ?? 0.0);
    final stepDist = parseDouble(json['extra_distance_step'] ?? json['extraDistanceStep'] ?? 1.0, 1.0);
    final freeThresh = parseDouble(json['free_shipping_amount'] ?? json['free_above'] ?? json['free_threshold'] ?? json['freeThreshold'] ?? 0.0);
    final minOrder = parseDouble(json['min_order_amount'] ?? json['minOrderAmount'] ?? 0.0);
    final radius = parseDouble(json['radius'] ?? 0.0);
    final model = (json['pricing_model'] ?? json['pricingModel'] ?? 'FLAT').toString().toUpperCase();
    final delBy = (json['delivery_by'] ?? json['deliveryBy'] ?? 'PARTNERS').toString().toUpperCase();
    final enabled = json['enabled'] != false;

    return ShopDeliveryOption(
      id: optId,
      type: rawType,
      title: title,
      subtitle: subtitle,
      speed: speed,
      badge: badge,
      enabled: enabled,
      pricingModel: model,
      deliveryCharge: charge,
      chargePerKm: chargeKm,
      baseDistance: baseDist,
      extraDistanceStep: stepDist > 0 ? stepDist : 1.0,
      freeShippingAmount: freeThresh,
      minOrderAmount: minOrder,
      radius: radius,
      deliveryBy: delBy,
      raw: json,
    );
  }

  factory ShopDeliveryOption.defaultStandard({double deliveryCharge = 40.0}) {
    return ShopDeliveryOption(
      type: 'STANDARD',
      title: 'Standard Delivery',
      subtitle: 'Standard door delivery',
      speed: '2–3 Business Days',
      badge: 'Standard',
      enabled: true,
      pricingModel: 'FLAT',
      deliveryCharge: deliveryCharge,
      chargePerKm: 0.0,
      baseDistance: 0.0,
      extraDistanceStep: 1.0,
      freeShippingAmount: 0.0,
      minOrderAmount: 0.0,
      radius: 0.0,
      deliveryBy: 'PARTNERS',
      raw: const {},
    );
  }

  Map<String, dynamic> toPayload(double finalFee) => {
    if (id != null) 'id': id,
    'type': type,
    'title': title,
    'speed': speed,
    'pricing_model': pricingModel,
    'delivery_charge': finalFee,
    'is_free': finalFee <= 0,
    'delivery_by': deliveryBy,
  };
}
