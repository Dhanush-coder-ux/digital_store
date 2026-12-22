// lib/models/product_model.dart
//
// Product+Inventory model matching the Inventory Service response schema.
//

import '../services/api_config.dart';

class ApiProduct {
  final String id;
  final String shopId;
  final String name;
  final String? description;
  final String? category;
  final double sellingPrice;
  final double? mrp;
  final double? costPrice;
  final String? unit;
  final List<String> imageUrls;
  final Map<String, dynamic>? typeInfos;     // has_variant, has_batch, has_serialno
  final Map<String, dynamic>? inventoryInfo; // quantity, reserved, available
  final List<Map<String, dynamic>> variants;
  final List<Map<String, dynamic>> batches;
  final bool isActive;
  final bool visibleOnline;
  final bool haveTracking;
  final String? barcode;
  final String? sku;
  final String? gst;
  final Map<String, dynamic>? customFields;
  final Map<String, dynamic>? additionalInfos;
  final List<Map<String, String>> additionalDetails;
  final dynamic returnPolicyField;
  final double? discountPercentField;
  final String? discountType;
  final double? discountAmountField;
  final String? createdAt;

  const ApiProduct({
    required this.id,
    required this.shopId,
    required this.name,
    this.description,
    this.category,
    required this.sellingPrice,
    this.mrp,
    this.costPrice,
    this.unit,
    this.imageUrls = const [],
    this.typeInfos,
    this.inventoryInfo,
    this.variants = const [],
    this.batches = const [],
    this.isActive = true,
    this.visibleOnline = false,
    this.haveTracking = true,
    this.barcode,
    this.sku,
    this.gst,
    this.customFields,
    this.additionalInfos,
    this.additionalDetails = const [],
    this.returnPolicyField,
    this.discountPercentField,
    this.discountType,
    this.discountAmountField,
    this.createdAt,
  });

  factory ApiProduct.fromJson(Map<String, dynamic> json) {
    List<String> parseImageUrls(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) {
        return raw
            .map((e) => ApiConfig.resolveMediaUrl(e?.toString()))
            .where((u) => u.isNotEmpty)
            .toList();
      }
      if (raw is String && raw.isNotEmpty) {
        final resolved = ApiConfig.resolveMediaUrl(raw);
        return resolved.isNotEmpty ? [resolved] : [];
      }
      return [];
    }

    List<Map<String, dynamic>> parseListOfMaps(dynamic raw) {
      if (raw == null) return [];
      if (raw is List) {
        return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return [];
    }

    double parseDouble(dynamic val) {
      if (val == null) return 0.0;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      return double.tryParse(val.toString()) ?? 0.0;
    }

    final productData = json['product'] is Map<String, dynamic>
        ? json['product'] as Map<String, dynamic>
        : json;
    final inventoryData = json['inventory'] is Map<String, dynamic>
        ? json['inventory'] as Map<String, dynamic>
        : null;

    final bool haveTracking = productData['have_tracking'] != false;

    // 1. Handle Variants Map or List
    List<Map<String, dynamic>> parsedVariants = [];
    if (productData['variants'] is Map) {
      final vMap = productData['variants'] as Map;
      parsedVariants = vMap.values.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } else if (productData['variants'] is List) {
      parsedVariants = parseListOfMaps(productData['variants']);
    }

    // 2. Handle Batches
    List<Map<String, dynamic>> parsedBatches = parseListOfMaps(productData['batch_infos'] ?? productData['batches']);

    // 3. Extract Selling Price, MRP, and Quantity
    double extractedSellingPrice = parseDouble(productData['selling_price'] ?? productData['price']);
    double extractedQty = 0;

    final topPricing = productData['pricing_infos'] is Map ? productData['pricing_infos'] as Map : {};
    final topPricingAdd = topPricing['additional_infos'] is Map ? topPricing['additional_infos'] as Map : {};
    final customFields = productData['custom_fields'] is Map ? productData['custom_fields'] as Map : {};
    final addInfos = productData['additional_infos'] is Map ? productData['additional_infos'] as Map : {};

    if (topPricing.containsKey('online_sell_price') && topPricing['online_sell_price'] != null) {
      extractedSellingPrice = parseDouble(topPricing['online_sell_price']);
    } else if (topPricing.containsKey('sell_price')) {
      extractedSellingPrice = parseDouble(topPricing['sell_price']);
    }

    // Extract MRP from top-level fields
    double? extractedMrp;
    if (productData['mrp'] != null) {
      extractedMrp = parseDouble(productData['mrp']);
    } else if (topPricing.containsKey('mrp') && topPricing['mrp'] != null) {
      extractedMrp = parseDouble(topPricing['mrp']);
    } else if (topPricingAdd.containsKey('mrp') && topPricingAdd['mrp'] != null) {
      extractedMrp = parseDouble(topPricingAdd['mrp']);
    } else if (customFields.containsKey('mrp') && customFields['mrp'] != null) {
      extractedMrp = parseDouble(customFields['mrp']);
    } else if (addInfos.containsKey('mrp') && addInfos['mrp'] != null) {
      extractedMrp = parseDouble(addInfos['mrp']);
    }

    final topStock = productData['stock_infos'] is Map ? productData['stock_infos'] as Map : {};
    if (topStock.containsKey('available_stocks')) {
      extractedQty = parseDouble(topStock['available_stocks']);
    } else if (topStock.containsKey('physical_stocks')) {
      extractedQty = parseDouble(topStock['physical_stocks']);
    }

    // If price/qty/mrp not found at top level, check top-level batches
    if (parsedBatches.isNotEmpty) {
      for (final b in parsedBatches) {
        final bPricing = b['pricing_infos'] is Map ? b['pricing_infos'] as Map : {};
        final bPricingAdd = bPricing['additional_infos'] is Map ? bPricing['additional_infos'] as Map : {};
        final bStock = b['stock_infos'] is Map ? b['stock_infos'] as Map : {};
        if (extractedSellingPrice == 0) {
          if (bPricing.containsKey('online_sell_price') && bPricing['online_sell_price'] != null) {
            extractedSellingPrice = parseDouble(bPricing['online_sell_price']);
          } else if (bPricing.containsKey('sell_price')) {
            extractedSellingPrice = parseDouble(bPricing['sell_price']);
          }
        }
        if (extractedMrp == null || extractedMrp == 0) {
          if (bPricing.containsKey('mrp') && bPricing['mrp'] != null) {
            final bm = parseDouble(bPricing['mrp']);
            if (bm > 0) extractedMrp = bm;
          } else if (bPricingAdd.containsKey('mrp') && bPricingAdd['mrp'] != null) {
            final bm = parseDouble(bPricingAdd['mrp']);
            if (bm > 0) extractedMrp = bm;
          } else if (b.containsKey('mrp') && b['mrp'] != null) {
            final bm = parseDouble(b['mrp']);
            if (bm > 0) extractedMrp = bm;
          }
        }
        if (bStock.containsKey('available_stocks') && bStock['available_stocks'] != null) {
          extractedQty += parseDouble(bStock['available_stocks']);
        } else if (bStock.containsKey('physical_stocks') && bStock['physical_stocks'] != null) {
          extractedQty += parseDouble(bStock['physical_stocks']);
        }
      }
    }

    // Inspect variants (and nested batch_infos inside variants)
    if (parsedVariants.isNotEmpty) {
      double variantStockSum = 0;
      double firstVariantPrice = 0;
      double? firstVariantMrp;

      for (final v in parsedVariants) {
        final vPrice = ApiProduct.getVariantPrice(v);
        final vMrp = ApiProduct.getVariantMrp(v);
        final vStock = ApiProduct.getVariantStock(v, haveTracking: haveTracking);

        if (firstVariantPrice == 0 && vPrice > 0) {
          firstVariantPrice = vPrice;
        }
        if (firstVariantMrp == null && vMrp != null && vMrp > 0) {
          firstVariantMrp = vMrp;
        }
        if (haveTracking) {
          variantStockSum += vStock;
        }
      }

      if (extractedSellingPrice == 0 && firstVariantPrice > 0) {
        extractedSellingPrice = firstVariantPrice;
      }
      if ((extractedMrp == null || extractedMrp == 0) && firstVariantMrp != null) {
        extractedMrp = firstVariantMrp;
      }
      if (extractedQty == 0 && variantStockSum > 0) {
        extractedQty = variantStockSum;
      }
    }

    // Extract explicit product discount_percent, discount_type, and discount_amount
    double? explicitDiscount;
    if (topPricing.containsKey('discount_percent') && topPricing['discount_percent'] != null) {
      explicitDiscount = parseDouble(topPricing['discount_percent']);
    } else if (topPricingAdd.containsKey('discount_percent') && topPricingAdd['discount_percent'] != null) {
      explicitDiscount = parseDouble(topPricingAdd['discount_percent']);
    } else if (productData.containsKey('discount_percent') && productData['discount_percent'] != null) {
      explicitDiscount = parseDouble(productData['discount_percent']);
    } else if (addInfos.containsKey('discount_percent') && addInfos['discount_percent'] != null) {
      explicitDiscount = parseDouble(addInfos['discount_percent']);
    } else if (customFields.containsKey('discount_percent') && customFields['discount_percent'] != null) {
      explicitDiscount = parseDouble(customFields['discount_percent']);
    }

    String? extractedDiscountType;
    if (topPricing.containsKey('discount_type') && topPricing['discount_type'] != null) {
      extractedDiscountType = topPricing['discount_type']?.toString();
    } else if (topPricingAdd.containsKey('discount_type') && topPricingAdd['discount_type'] != null) {
      extractedDiscountType = topPricingAdd['discount_type']?.toString();
    } else if (productData.containsKey('discount_type') && productData['discount_type'] != null) {
      extractedDiscountType = productData['discount_type']?.toString();
    } else if (addInfos.containsKey('discount_type') && addInfos['discount_type'] != null) {
      extractedDiscountType = addInfos['discount_type']?.toString();
    } else if (customFields.containsKey('discount_type') && customFields['discount_type'] != null) {
      extractedDiscountType = customFields['discount_type']?.toString();
    }

    double? extractedDiscountAmount;
    if (topPricing.containsKey('discount_amount') && topPricing['discount_amount'] != null) {
      extractedDiscountAmount = parseDouble(topPricing['discount_amount']);
    } else if (topPricing.containsKey('discount_value') && topPricing['discount_value'] != null) {
      extractedDiscountAmount = parseDouble(topPricing['discount_value']);
    } else if (topPricingAdd.containsKey('discount_amount') && topPricingAdd['discount_amount'] != null) {
      extractedDiscountAmount = parseDouble(topPricingAdd['discount_amount']);
    } else if (topPricingAdd.containsKey('discount_value') && topPricingAdd['discount_value'] != null) {
      extractedDiscountAmount = parseDouble(topPricingAdd['discount_value']);
    } else if (productData.containsKey('discount_amount') && productData['discount_amount'] != null) {
      extractedDiscountAmount = parseDouble(productData['discount_amount']);
    } else if (productData.containsKey('discount_value') && productData['discount_value'] != null) {
      extractedDiscountAmount = parseDouble(productData['discount_value']);
    } else if (addInfos.containsKey('discount_amount') && addInfos['discount_amount'] != null) {
      extractedDiscountAmount = parseDouble(addInfos['discount_amount']);
    } else if (addInfos.containsKey('discount_value') && addInfos['discount_value'] != null) {
      extractedDiscountAmount = parseDouble(addInfos['discount_value']);
    } else if (customFields.containsKey('discount_amount') && customFields['discount_amount'] != null) {
      extractedDiscountAmount = parseDouble(customFields['discount_amount']);
    } else if (customFields.containsKey('discount_value') && customFields['discount_value'] != null) {
      extractedDiscountAmount = parseDouble(customFields['discount_value']);
    }

    if (!haveTracking && extractedQty == 0) {
      extractedQty = 999.0;
    }

    // 4. Extract Category and Unit names
    String? categoryName = productData['category']?.toString();
    if (productData['category_infos'] is Map && (productData['category_infos'] as Map).containsKey('name')) {
      categoryName = productData['category_infos']['name'];
    }

    String? unitName = productData['unit']?.toString();
    if (productData['unit_infos'] is Map && (productData['unit_infos'] as Map).containsKey('name')) {
      unitName = productData['unit_infos']['name'];
    }

    // 5. Build final map for inventory
    Map<String, dynamic> computedInventoryInfo = {'available': extractedQty};
    if (inventoryData != null) {
      computedInventoryInfo.addAll(inventoryData);
    } else if (json['inventory_info'] is Map) {
      computedInventoryInfo.addAll(json['inventory_info'] as Map<String, dynamic>);
    }
    if (computedInventoryInfo['available'] == null) {
      computedInventoryInfo['available'] = extractedQty;
    }

    return ApiProduct(
      id: productData['id']?.toString() ?? json['id']?.toString() ?? '',
      shopId: productData['shop_id']?.toString() ??
          json['shop_id']?.toString() ??
          '',
      name: productData['name']?.toString() ?? 'Unknown Product',
      description: productData['description']?.toString(),
      category: categoryName,
      sellingPrice: extractedSellingPrice,
      mrp: (extractedMrp != null && extractedMrp > 0) ? extractedMrp : null,
      costPrice: productData['cost_price'] != null
          ? parseDouble(productData['cost_price'])
          : null,
      unit: unitName,
      imageUrls: parseImageUrls(productData['image_urls'] ?? productData['image_url'] ?? productData['images'] ?? json['image_urls']),
      typeInfos: productData['type_infos'] is Map
          ? Map<String, dynamic>.from(productData['type_infos'] as Map)
          : null,
      inventoryInfo: computedInventoryInfo,
      variants: parsedVariants,
      batches: parsedBatches,
      isActive: (productData['is_active'] != false) || (productData['visible_online'] == true),
      visibleOnline: productData['visible_online'] != false,
      haveTracking: haveTracking,
      barcode: productData['barcode']?.toString(),
      sku: productData['sku']?.toString(),
      gst: productData['gst']?.toString() ?? json['gst']?.toString(),
      customFields: productData['custom_fields'] is Map
          ? Map<String, dynamic>.from(productData['custom_fields'] as Map)
          : null,
      additionalInfos: productData['additional_infos'] is Map
          ? Map<String, dynamic>.from(productData['additional_infos'] as Map)
          : null,
      additionalDetails: parseListOfMaps(
        productData['additional_details'] ??
            json['additional_details'] ??
            (productData['custom_fields'] is Map ? productData['custom_fields']['additional_details'] : null),
      )
          .map((m) => {
                'title': (m['title'] ?? m['field_name'] ?? m['key'] ?? '').toString().trim(),
                'content': (m['content'] ?? m['value'] ?? '').toString().trim(),
              })
          .where((m) => m['title']!.isNotEmpty && m['content']!.isNotEmpty)
          .toList(),
      returnPolicyField: productData['return_policy'] ??
          productData['refund_policy'] ??
          json['return_policy'] ??
          json['refund_policy'] ??
          (productData['additional_infos'] is Map
              ? (productData['additional_infos']['return_policy'] ?? productData['additional_infos']['refund_policy'])
              : null) ??
          (productData['custom_fields'] is Map
              ? (productData['custom_fields']['return_policy'] ?? productData['custom_fields']['refund_policy'])
              : null),
      discountPercentField: (explicitDiscount != null && explicitDiscount > 0) ? explicitDiscount : null,
      discountType: extractedDiscountType,
      discountAmountField: (extractedDiscountAmount != null && extractedDiscountAmount > 0) ? extractedDiscountAmount : null,
      createdAt: productData['created_at']?.toString(),
    );
  }

  /// Primary image URL or null
  String? get primaryImage => imageUrls.isNotEmpty ? imageUrls.first : null;

  /// Has variant options
  bool get hasVariant => variants.isNotEmpty || typeInfos?['has_variant'] == true;

  /// Has batch tracking
  bool get hasBatch => batches.isNotEmpty || typeInfos?['has_batch'] == true;

  /// Has serial number tracking
  bool get hasSerialNo => typeInfos?['has_serialno'] == true;

  /// Available quantity from inventory
  double get availableQty {
    if (!haveTracking) return 999.0;
    if (inventoryInfo == null) return 0;
    return double.tryParse(
            inventoryInfo!['available']?.toString() ??
            inventoryInfo!['quantity']?.toString() ?? '0') ??
        0;
  }

  /// Whether product is in stock
  bool get isInStock => !haveTracking || availableQty > 0;

  /// Convenience getter: Return Policy
  dynamic get returnPolicy {
    if (returnPolicyField != null) {
      return returnPolicyField;
    }
    if (additionalInfos != null && additionalInfos!['return_policy'] != null) {
      return additionalInfos!['return_policy'];
    }
    if (customFields != null && customFields!['return_policy'] != null) {
      return customFields!['return_policy'];
    }
    return null;
  }

  /// Base price before any discounts (selling price if available, else fallback to mrp)
  double get basePrice => sellingPrice > 0 ? sellingPrice : (mrp ?? 0);

  /// Effective display price (what the customer actually pays after product discount)
  double get displayPrice => effectivePrice;

  /// Extract selling price from a variant map (checking variant pricing_infos and nested batch_infos)
  static double getVariantPrice(Map<String, dynamic> v) {
    final vPricing = v['pricing_infos'] is Map ? v['pricing_infos'] as Map : {};
    double p = 0;
    if (vPricing['online_sell_price'] != null) {
      p = double.tryParse(vPricing['online_sell_price'].toString()) ?? 0;
    }
    if (p == 0 && vPricing['sell_price'] != null) {
      p = double.tryParse(vPricing['sell_price'].toString()) ?? 0;
    }
    if (p == 0 && v['selling_price'] != null) {
      p = double.tryParse(v['selling_price'].toString()) ?? 0;
    }

    // Check nested batch_infos in variant
    if (p == 0 && v['batch_infos'] is List && (v['batch_infos'] as List).isNotEmpty) {
      for (final b in (v['batch_infos'] as List)) {
        if (b is Map && b['pricing_infos'] is Map) {
          final bp = b['pricing_infos'] as Map;
          if (bp['online_sell_price'] != null) {
            p = double.tryParse(bp['online_sell_price'].toString()) ?? 0;
          }
          if (p == 0 && bp['sell_price'] != null) {
            p = double.tryParse(bp['sell_price'].toString()) ?? 0;
          }
          if (p > 0) break;
        }
      }
    }
    return p;
  }

  /// Extract available stock quantity from a variant map (checking variant stock_infos and nested batch_infos)
  static double getVariantStock(Map<String, dynamic> v, {bool haveTracking = true}) {
    if (!haveTracking) return 999.0;

    final vStock = v['stock_infos'] is Map ? v['stock_infos'] as Map : {};
    double stock = 0;
    if (vStock.containsKey('available_stocks') && vStock['available_stocks'] != null) {
      stock = double.tryParse(vStock['available_stocks'].toString()) ?? 0;
    } else if (vStock.containsKey('physical_stocks') && vStock['physical_stocks'] != null) {
      stock = double.tryParse(vStock['physical_stocks'].toString()) ?? 0;
    }

    // Check nested batch_infos in variant
    if (stock == 0 && v['batch_infos'] is List && (v['batch_infos'] as List).isNotEmpty) {
      for (final b in (v['batch_infos'] as List)) {
        if (b is Map && b['stock_infos'] is Map) {
          final bs = b['stock_infos'] as Map;
          if (bs['available_stocks'] != null) {
            stock += double.tryParse(bs['available_stocks'].toString()) ?? 0;
          } else if (bs['physical_stocks'] != null) {
            stock += double.tryParse(bs['physical_stocks'].toString()) ?? 0;
          }
        }
      }
    }
    return stock;
  }

  /// Extract MRP from a variant map (checking variant pricing_infos, additional_infos, custom_fields, and nested batch_infos)
  static double? getVariantMrp(Map<String, dynamic> v) {
    final vPricing = v['pricing_infos'] is Map ? v['pricing_infos'] as Map : {};
    final vPricingAdd = vPricing['additional_infos'] is Map ? vPricing['additional_infos'] as Map : {};
    final vAdd = v['additional_infos'] is Map ? v['additional_infos'] as Map : {};
    final vCustom = v['custom_fields'] is Map ? v['custom_fields'] as Map : {};

    double? m;
    if (vPricing['mrp'] != null) {
      m = double.tryParse(vPricing['mrp'].toString());
    } else if (vPricingAdd['mrp'] != null) {
      m = double.tryParse(vPricingAdd['mrp'].toString());
    } else if (v['mrp'] != null) {
      m = double.tryParse(v['mrp'].toString());
    } else if (vAdd['mrp'] != null) {
      m = double.tryParse(vAdd['mrp'].toString());
    } else if (vCustom['mrp'] != null) {
      m = double.tryParse(vCustom['mrp'].toString());
    }

    if (m == null || m == 0) {
      // Check nested batch_infos in variant
      if (v['batch_infos'] is List && (v['batch_infos'] as List).isNotEmpty) {
        for (final b in (v['batch_infos'] as List)) {
          if (b is Map) {
            if (b['pricing_infos'] is Map) {
              final bp = b['pricing_infos'] as Map;
              if (bp['mrp'] != null) {
                final bm = double.tryParse(bp['mrp'].toString());
                if (bm != null && bm > 0) { m = bm; break; }
              }
            } else if (b['mrp'] != null) {
              final bm = double.tryParse(b['mrp'].toString());
              if (bm != null && bm > 0) { m = bm; break; }
            }
          }
        }
      }
    }

    return (m != null && m > 0) ? m : null;
  }

  /// Extract discount percentage from a variant map
  static double? getVariantDiscountPercent(Map<String, dynamic> v) {
    final vPricing = v['pricing_infos'] is Map ? v['pricing_infos'] as Map : {};
    final vPricingAdd = vPricing['additional_infos'] is Map ? vPricing['additional_infos'] as Map : {};
    final vAdd = v['additional_infos'] is Map ? v['additional_infos'] as Map : {};
    final vCustom = v['custom_fields'] is Map ? v['custom_fields'] as Map : {};

    double? disc;
    if (vPricing['discount_percent'] != null) {
      disc = double.tryParse(vPricing['discount_percent'].toString());
    } else if (vPricingAdd['discount_percent'] != null) {
      disc = double.tryParse(vPricingAdd['discount_percent'].toString());
    } else if (v['discount_percent'] != null) {
      disc = double.tryParse(v['discount_percent'].toString());
    } else if (vAdd['discount_percent'] != null) {
      disc = double.tryParse(vAdd['discount_percent'].toString());
    } else if (vCustom['discount_percent'] != null) {
      disc = double.tryParse(vCustom['discount_percent'].toString());
    }
    return (disc != null && disc > 0) ? disc : null;
  }

  /// Extract discount type from a variant map ('price' / 'percent' / 'amount' / 'percentage')
  static String? getVariantDiscountType(Map<String, dynamic> v) {
    final vPricing = v['pricing_infos'] is Map ? v['pricing_infos'] as Map : {};
    final vPricingAdd = vPricing['additional_infos'] is Map ? vPricing['additional_infos'] as Map : {};
    final vAdd = v['additional_infos'] is Map ? v['additional_infos'] as Map : {};
    final vCustom = v['custom_fields'] is Map ? v['custom_fields'] as Map : {};

    if (vPricing['discount_type'] != null) return vPricing['discount_type']?.toString();
    if (vPricingAdd['discount_type'] != null) return vPricingAdd['discount_type']?.toString();
    if (v['discount_type'] != null) return v['discount_type']?.toString();
    if (vAdd['discount_type'] != null) return vAdd['discount_type']?.toString();
    if (vCustom['discount_type'] != null) return vCustom['discount_type']?.toString();
    return null;
  }

  /// Extract discount amount from a variant map
  static double? getVariantDiscountAmount(Map<String, dynamic> v) {
    final vPricing = v['pricing_infos'] is Map ? v['pricing_infos'] as Map : {};
    final vPricingAdd = vPricing['additional_infos'] is Map ? vPricing['additional_infos'] as Map : {};
    final vAdd = v['additional_infos'] is Map ? v['additional_infos'] as Map : {};
    final vCustom = v['custom_fields'] is Map ? v['custom_fields'] as Map : {};

    double? parseVal(dynamic val) => val != null ? double.tryParse(val.toString()) : null;

    final amt = parseVal(vPricing['discount_amount']) ??
        parseVal(vPricing['discount_value']) ??
        parseVal(vPricingAdd['discount_amount']) ??
        parseVal(vPricingAdd['discount_value']) ??
        parseVal(v['discount_amount']) ??
        parseVal(v['discount_value']) ??
        parseVal(vAdd['discount_amount']) ??
        parseVal(vAdd['discount_value']) ??
        parseVal(vCustom['discount_amount']) ??
        parseVal(vCustom['discount_value']);

    return (amt != null && amt > 0) ? amt : null;
  }

  /// Whether product has an amount-based (flat ₹) discount
  bool get isAmountDiscount =>
      discountType == 'price' ||
      discountType == 'amount' ||
      (discountAmountField != null &&
          discountAmountField! > 0 &&
          (discountPercentField == null || discountPercentField == 0));

  /// Amount-based discount value
  double get discountAmount => discountAmountField ?? 0.0;

  /// Effective product-level discount in currency
  double get productDiscountAmount {
    final base = basePrice;
    if (base <= 0) return 0.0;
    if (isAmountDiscount && discountAmount > 0) {
      return discountAmount > base ? base : discountAmount;
    }
    if (discountPercentField != null && discountPercentField! > 0) {
      return base * (discountPercentField! / 100.0);
    }
    return 0.0;
  }

  /// Effective price after product discount (before any store-wide discount)
  double get effectivePrice {
    final base = basePrice;
    final disc = productDiscountAmount;
    final eff = base - disc;
    return eff > 0 ? eff : 0.0;
  }

  /// Strikethrough price to show when there's a discount or MRP > effectivePrice
  double? get strikethroughPrice {
    final eff = effectivePrice;
    final base = basePrice;
    if (mrp != null && mrp! > eff) {
      return mrp;
    }
    if (productDiscountAmount > 0 && base > eff) {
      return base;
    }
    return null;
  }

  /// Exact amount saved if MRP > effectivePrice or if product has discount
  double get savedAmount {
    final strike = strikethroughPrice;
    final eff = effectivePrice;
    if (strike != null && strike > eff) {
      return strike - eff;
    }
    return 0.0;
  }

  /// Discount percentage (e.g. 25.0 for 25% OFF)
  double? get discountPercent {
    if (discountPercentField != null && discountPercentField! > 0) {
      return discountPercentField;
    }
    final strike = strikethroughPrice;
    final eff = effectivePrice;
    if (strike != null && strike > 0 && strike > eff) {
      return ((strike - eff) / strike * 100);
    }
    return null;
  }

  /// Whether product has an active discount
  bool get hasDiscount =>
      productDiscountAmount > 0 || (strikethroughPrice != null && strikethroughPrice! > effectivePrice);

  /// Effective price when considering a store-wide discount (if any)
  double effectivePriceWithStoreDiscount(double storeDiscountPercent) {
    final base = effectivePrice;
    if (storeDiscountPercent <= 0) return base;
    return base * (1.0 - (storeDiscountPercent / 100.0));
  }

  /// Effective savings considering both product discount and store-wide discount
  double effectiveSavingsWithStoreDiscount(double storeDiscountPercent) {
    final effPrice = effectivePriceWithStoreDiscount(storeDiscountPercent);
    final strike = strikethroughPrice ?? basePrice;
    return (strike > effPrice) ? (strike - effPrice) : 0.0;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'shop_id': shopId,
        'name': name,
        'description': description,
        'category': category,
        'selling_price': sellingPrice,
        'mrp': mrp,
        'unit': unit,
        'image_url': imageUrls,
        'type_infos': typeInfos,
        'is_active': isActive,
        'visible_online': visibleOnline,
        'have_tracking': haveTracking,
        'barcode': barcode,
        'sku': sku,
        'gst': gst,
      };
}
