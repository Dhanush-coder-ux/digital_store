// lib/models/cart_session_model.dart
//
// CartSessionItem model matching the Cart Service response schema.
//

import '../services/api_config.dart';

class CartSessionItem {
  final String productId;
  final String shopId;
  final String? variantId;
  final String? batchId;
  final List<Map<String, dynamic>>? serialnoInfos;
  final double qty;
  final String? unit;
  final Map<String, dynamic>? itemInfo;

  const CartSessionItem({
    required this.productId,
    required this.shopId,
    this.variantId,
    this.batchId,
    this.serialnoInfos,
    this.qty = 1,
    this.unit,
    this.itemInfo,
  });

  factory CartSessionItem.fromJson(Map<String, dynamic> json) {
    double parseDouble(dynamic val) {
      if (val == null) return 1.0;
      if (val is double) return val;
      if (val is int) return val.toDouble();
      return double.tryParse(val.toString()) ?? 1.0;
    }

    return CartSessionItem(
      productId: json['product_id']?.toString() ?? json['product']?['id']?.toString() ?? '',
      shopId: json['shop_id']?.toString() ?? json['product']?['shop_id']?.toString() ?? '',
      variantId: json['variant_id']?.toString(),
      batchId: json['batch_id']?.toString(),
      serialnoInfos: json['serialno_infos'] is List
          ? (json['serialno_infos'] as List).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
          : null,
      qty: parseDouble(json['qty'] ?? json['quantity']),
      unit: json['unit']?.toString(),
      itemInfo: json['item_info'] is Map<String, dynamic>
          ? json['item_info'] as Map<String, dynamic>
          : json['product'] is Map<String, dynamic>
              ? json['product'] as Map<String, dynamic>
              : null,
    );
  }

  /// Product name from enriched item info
  String get productName {
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map && product['name'] != null) {
      return product['name'].toString();
    }
    return 'Product';
  }

  /// Product image URL from enriched item info
  String? get productImage {
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      final imgs = product['image_urls'] ?? product['image_url'];
      if (imgs is List && imgs.isNotEmpty) {
        final resolved = ApiConfig.resolveMediaUrl(imgs.first?.toString());
        return resolved.isNotEmpty ? resolved : null;
      }
    }
    return null;
  }

  /// Convenience getter: Return Policy from enriched item info
  dynamic get returnPolicy {
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      if (product['return_policy'] != null) return product['return_policy'];
      if (product['refund_policy'] != null) return product['refund_policy'];
      if (product['additional_infos'] is Map && product['additional_infos']['return_policy'] != null) {
        return product['additional_infos']['return_policy'];
      }
      if (product['additional_infos'] is Map && product['additional_infos']['refund_policy'] != null) {
        return product['additional_infos']['refund_policy'];
      }
      if (product['custom_fields'] is Map && product['custom_fields']['return_policy'] != null) {
        return product['custom_fields']['return_policy'];
      }
    }
    return null;
  }

  /// Selling price from enriched item info (after product-level discount if any)
  double get sellingPrice {
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      double parseDouble(dynamic val) {
        if (val == null) return 0.0;
        if (val is double) return val;
        if (val is int) return val.toDouble();
        return double.tryParse(val.toString()) ?? 0.0;
      }

      double basePrice = 0.0;
      double? discAmount;
      double? discPercent;
      String? discType;

      // If variant has price, use it
      if (variantId != null) {
        final variants = product['variants'];
        Map? vMap;
        if (variants is Map && variants[variantId] is Map) {
          vMap = variants[variantId] as Map;
        } else if (variants is List) {
          for (final e in variants) {
            if (e is Map && e['id']?.toString() == variantId) {
              vMap = e;
              break;
            }
          }
        }
        if (vMap != null) {
          final vPricing = vMap['pricing_infos'];
          if (vPricing is Map) {
            final p = vPricing['online_sell_price'] ?? vPricing['sell_price'];
            if (p != null && parseDouble(p) > 0) {
              basePrice = parseDouble(p);
            }
            discType ??= vPricing['discount_type']?.toString();
            if (vPricing['discount_amount'] != null) discAmount = parseDouble(vPricing['discount_amount']);
            if (vPricing['discount_value'] != null) discAmount ??= parseDouble(vPricing['discount_value']);
            if (vPricing['discount_percent'] != null) discPercent = parseDouble(vPricing['discount_percent']);
          }
          if (vMap['batch_infos'] is List && (vMap['batch_infos'] as List).isNotEmpty) {
            for (final b in (vMap['batch_infos'] as List)) {
              if (b is Map && b['pricing_infos'] is Map) {
                final bp = b['pricing_infos'] as Map;
                final p = bp['online_sell_price'] ?? bp['sell_price'];
                if (p != null && parseDouble(p) > 0) {
                  basePrice = parseDouble(p);
                  break;
                }
              }
            }
          }
          if (basePrice == 0 && vMap['selling_price'] != null) {
            basePrice = parseDouble(vMap['selling_price']);
          }
          discType ??= vMap['discount_type']?.toString();
          if (vMap['discount_amount'] != null) discAmount ??= parseDouble(vMap['discount_amount']);
          if (vMap['discount_value'] != null) discAmount ??= parseDouble(vMap['discount_value']);
          if (vMap['discount_percent'] != null) discPercent ??= parseDouble(vMap['discount_percent']);
        }
      }
      
      // If batch has price, use it
      if (basePrice == 0 && batchId != null) {
        final batches = product['batch_infos'] ?? product['batches'];
        if (batches is List) {
          for (final b in batches) {
            if (b is Map && b['id']?.toString() == batchId) {
              if (b['pricing_infos'] is Map) {
                final bp = b['pricing_infos'] as Map;
                final p = bp['online_sell_price'] ?? bp['sell_price'];
                if (p != null && parseDouble(p) > 0) {
                  basePrice = parseDouble(p);
                  break;
                }
              }
            }
          }
        }
      }

      // Base product price
      if (basePrice == 0) {
        final basePricing = product['pricing_infos'];
        if (basePricing is Map) {
          final p = basePricing['online_sell_price'] ?? basePricing['sell_price'];
          if (p != null && parseDouble(p) > 0) {
            basePrice = parseDouble(p);
          }
          discType ??= basePricing['discount_type']?.toString();
          if (basePricing['discount_amount'] != null) discAmount ??= parseDouble(basePricing['discount_amount']);
          if (basePricing['discount_value'] != null) discAmount ??= parseDouble(basePricing['discount_value']);
          if (basePricing['discount_percent'] != null) discPercent = parseDouble(basePricing['discount_percent']);
        }
      }

      if (basePrice == 0) {
        basePrice = parseDouble(product['selling_price']);
      }

      // Check product-level discount fields
      discType ??= product['discount_type']?.toString();
      if (product['discount_amount'] != null) discAmount ??= parseDouble(product['discount_amount']);
      if (product['discount_value'] != null) discAmount ??= parseDouble(product['discount_value']);
      if (product['discount_percent'] != null) discPercent ??= parseDouble(product['discount_percent']);

      final additional = product['additional_infos'];
      if (additional is Map) {
        discType ??= additional['discount_type']?.toString();
        if (additional['discount_amount'] != null) discAmount ??= parseDouble(additional['discount_amount']);
        if (additional['discount_value'] != null) discAmount ??= parseDouble(additional['discount_value']);
        if (additional['discount_percent'] != null) discPercent ??= parseDouble(additional['discount_percent']);
      }

      final custom = product['custom_fields'];
      if (custom is Map) {
        discType ??= custom['discount_type']?.toString();
        if (custom['discount_amount'] != null) discAmount ??= parseDouble(custom['discount_amount']);
        if (custom['discount_value'] != null) discAmount ??= parseDouble(custom['discount_value']);
        if (custom['discount_percent'] != null) discPercent ??= parseDouble(custom['discount_percent']);
      }

      if (basePrice > 0) {
        final bool isAmount = discType == 'price' || discType == 'amount' || (discAmount != null && discAmount > 0 && (discPercent == null || discPercent == 0));
        double deduction = 0.0;
        if (isAmount && discAmount != null && discAmount > 0) {
          deduction = discAmount > basePrice ? basePrice : discAmount;
        } else if (discPercent != null && discPercent > 0) {
          deduction = basePrice * (discPercent / 100.0);
        }
        final eff = basePrice - deduction;
        return eff > 0 ? eff : 0.0;
      }
      return basePrice;
    }
    return 0;
  }

  /// Variant name
  String? get variantName {
    if (variantId == null) return null;
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      final variants = product['variants'];
      if (variants is Map) {
        final v = variants[variantId];
        if (v is Map) return v['name']?.toString();
      } else if (variants is List) {
        for (final e in variants) {
          if (e is Map && e['id']?.toString() == variantId) {
            return e['name']?.toString();
          }
        }
      }
    }
    return null;
  }

  /// Batch name
  String? get batchName {
    if (batchId == null) return null;
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      final batches = product['batch_infos'] ?? product['batches'];
      if (batches is List) {
        for (final b in batches) {
          if (b is Map && b['id']?.toString() == batchId) {
            return b['name']?.toString();
          }
        }
      }
    }
    return null;
  }

  /// Serial name
  String? get serialName {
    if (serialnoInfos != null && serialnoInfos!.isNotEmpty) {
      return serialnoInfos!
          .map((e) => e['name']?.toString() ?? '')
          .where((s) => s.isNotEmpty)
          .join(', ');
    }
    return null;
  }

  /// Raw GST rate percentage (e.g., 18.0 for "18%")
  double get gstRate {
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      final rawGst = product['gst'];
      if (rawGst != null) {
        final cleaned = rawGst.toString().replaceAll('%', '').trim();
        final parsed = double.tryParse(cleaned);
        if (parsed != null && parsed > 0) return parsed;
      }
    }
    return 0.0;
  }

  /// Unit GST amount based on inclusive selling price
  double get unitGstAmount {
    if (gstRate <= 0) return 0.0;
    // Selling price is inclusive of GST: GST = SP * (rate / 100)
    final calculated = sellingPrice * (gstRate / 100.0);
    return double.parse(calculated.toStringAsFixed(2));
  }

  /// Unit base price excluding GST
  double get unitBasePrice {
    final base = sellingPrice - unitGstAmount;
    return double.parse(base.toStringAsFixed(2));
  }

  /// Total base price for line item
  double get lineBasePrice => double.parse((unitBasePrice * qty).toStringAsFixed(2));

  /// Total GST amount for line item
  double get lineGstAmount => double.parse((unitGstAmount * qty).toStringAsFixed(2));

  /// Line total (Base Price + GST = Selling Price * qty)
  double get lineTotal => sellingPrice * qty;

  /// Effective MRP per unit from enriched item info
  double? get mrp {
    final product = itemInfo?['product'] ?? itemInfo;
    if (product is Map) {
      if (variantId != null) {
        final variants = product['variants'];
        Map? vMap;
        if (variants is Map && variants[variantId] is Map) {
          vMap = variants[variantId] as Map;
        } else if (variants is List) {
          for (final e in variants) {
            if (e is Map && e['id']?.toString() == variantId) {
              vMap = e;
              break;
            }
          }
        }
        if (vMap != null) {
          final vPricing = vMap['pricing_infos'];
          if (vPricing is Map && vPricing['mrp'] != null) {
            final vm = double.tryParse(vPricing['mrp'].toString());
            if (vm != null && vm > 0) return vm;
          }
          if (vMap['mrp'] != null) {
            final vm = double.tryParse(vMap['mrp'].toString());
            if (vm != null && vm > 0) return vm;
          }
          if (vMap['batch_infos'] is List && (vMap['batch_infos'] as List).isNotEmpty) {
            for (final b in (vMap['batch_infos'] as List)) {
              if (b is Map) {
                if (b['pricing_infos'] is Map && b['pricing_infos']['mrp'] != null) {
                  final bm = double.tryParse(b['pricing_infos']['mrp'].toString());
                  if (bm != null && bm > 0) return bm;
                }
                if (b['mrp'] != null) {
                  final bm = double.tryParse(b['mrp'].toString());
                  if (bm != null && bm > 0) return bm;
                }
              }
            }
          }
        }
      }

      if (batchId != null) {
        final batches = product['batch_infos'] ?? product['batches'];
        if (batches is List) {
          for (final b in batches) {
            if (b is Map && b['id']?.toString() == batchId) {
              if (b['pricing_infos'] is Map && b['pricing_infos']['mrp'] != null) {
                final bm = double.tryParse(b['pricing_infos']['mrp'].toString());
                if (bm != null && bm > 0) return bm;
              }
              if (b['mrp'] != null) {
                final bm = double.tryParse(b['mrp'].toString());
                if (bm != null && bm > 0) return bm;
              }
            }
          }
        }
      }

      final basePricing = product['pricing_infos'];
      if (basePricing is Map && basePricing['mrp'] != null) {
        final bm = double.tryParse(basePricing['mrp'].toString());
        if (bm != null && bm > 0) return bm;
      }
      if (product['mrp'] != null) {
        final bm = double.tryParse(product['mrp'].toString());
        if (bm != null && bm > 0) return bm;
      }
      // If no explicit MRP, check if base price was higher than discounted selling price
      final baseSelling = double.tryParse(basePricing is Map ? (basePricing['online_sell_price'] ?? basePricing['sell_price'])?.toString() ?? '' : '') ??
          (double.tryParse(product['selling_price']?.toString() ?? '0') ?? 0.0);
      if (baseSelling > sellingPrice) {
        return baseSelling;
      }
    }
    return null;
  }

  /// Amount saved per unit
  double get unitSavings {
    final m = mrp;
    final sp = sellingPrice;
    if (m != null && m > sp) return m - sp;
    return 0.0;
  }

  /// Total amount saved for this line item
  double get totalSavings => unitSavings * qty;

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'shop_id': shopId,
        'variant_id': variantId,
        'batch_id': batchId,
        'serialno_infos': serialnoInfos,
        'qty': qty,
        'unit': unit,
        'item_info': itemInfo,
      };
}
