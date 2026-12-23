import '../services/delivery_eligibility_service.dart';
import '../models/providers.dart';
// lib/screens/api_product_detail_page.dart
//
// Premium Product Detail Experience — Warm, Light, Customer-Focused Mobile Shopping
//
// Design System:
// - Warm ivory canvas (#FCFAF6) & pure white surfaces (#FFFFFF)
// - Restrained amber (#D99A32) for primary actions and active selections
// - Deep warm text (#493629) & muted secondary text (#8A7664)
// - Subtle warm borders (#EDE5D8) & complementary sage green (#258A68) for stock/success
//
// Key Features:
// 1. Swipeable image gallery with natural aspect ratio, micro-indicator, and thumbnail strip.
// 2. Clear product identity, category tag, store storefront link, and star ratings.
// 3. Humanized variant attributes (e.g. "8 GB RAM" instead of "variant : ram : 8").
// 4. Clean selectable option cards with in-stock, selected, and out-of-stock states.
// 5. Delivery promise, expandable product description, return policy, and technical specs.
// 6. Sticky bottom purchase bar with integrated quantity stepper and prominent amber CTA.
// 7. Full synchronization with ApiCartProvider, FavoritesApiProvider, and ReviewProvider.
//

import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/product_model.dart';
import '../models/shop_model.dart';
import '../models/return_policy_helper.dart';
import '../models/api_cart_provider.dart';
import '../models/favorites_api_provider.dart';
import '../models/review_provider.dart';
import '../core/auth/auth_provider.dart';
import '../theme/app_theme.dart';
import '../utils/snackbar_util.dart';
import 'api_checkout_page.dart';
import 'api_shop_details_page.dart';

class ApiProductDetailPage extends StatefulWidget {
  final ApiProduct product;
  final Shop shop;

  const ApiProductDetailPage({
    super.key,
    required this.product,
    required this.shop,
  });

  @override
  State<ApiProductDetailPage> createState() => _ApiProductDetailPageState();
}

class _ApiProductDetailPageState extends State<ApiProductDetailPage> {
  late final PageController _pageController;
  int _currentImageIndex = 0;
  int _qty = 1;
  String? _selectedVariantId;
  String? _selectedBatchId;
  bool _isDescriptionExpanded = false;

  // ═══════════════════════════════════════════════════════════════════
  // STATE INITIALIZATION & DISPOSAL
  // ═══════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // Default select first available variant/batch
    if (widget.product.variants.isNotEmpty) {
      Map<String, dynamic>? initialVariant;
      for (final v in widget.product.variants) {
        final stock = ApiProduct.getVariantStock(v, haveTracking: widget.product.haveTracking);
        final price = ApiProduct.getVariantPrice(v);
        if (stock > 0 || price > 0) {
          initialVariant = v;
          break;
        }
      }
      initialVariant ??= widget.product.variants.first;
      _selectedVariantId = initialVariant['id']?.toString();
    }

    if (widget.product.batches.isNotEmpty) {
      Map<String, dynamic>? initialBatch;
      for (final b in widget.product.batches) {
        final bStock = b['stock_infos'] is Map ? b['stock_infos'] as Map : {};
        final qty = (bStock['available_stocks'] as num?)?.toDouble() ??
            (bStock['physical_stocks'] as num?)?.toDouble() ??
            (b['available_qty'] as num?)?.toDouble() ??
            (b['stock'] as num?)?.toDouble() ??
            0;
        if (qty > 0) {
          initialBatch = b;
          break;
        }
      }
      initialBatch ??= widget.product.batches.first;
      _selectedBatchId = initialBatch['id']?.toString();
    }

    // Refresh reviews for shop and pre-warm cart session
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReviewProvider>().fetchShopReviews(widget.shop.id);
      context.read<ApiCartProvider>().initCart(widget.shop.id);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════
  // COMPUTED GETTERS
  // ═══════════════════════════════════════════════════════════════════

  List<String> get _images => widget.product.imageUrls;

  Map<String, dynamic>? get _selectedVariant {
    if (_selectedVariantId == null || widget.product.variants.isEmpty) return null;
    for (final v in widget.product.variants) {
      if (v['id']?.toString() == _selectedVariantId) return v;
    }
    return widget.product.variants.first;
  }

  double get _effectivePrice {
    if (_selectedVariant != null) {
      final vp = ApiProduct.getVariantPrice(_selectedVariant!);
      if (vp > 0) return vp;
    }
    return widget.product.basePrice;
  }

  double? get _effectiveProductDiscountPercent {
    if (_selectedVariant != null) {
      final vd = ApiProduct.getVariantDiscountPercent(_selectedVariant!);
      if (vd != null && vd > 0) return vd;
    }
    return widget.product.discountPercentField;
  }

  bool get _effectiveIsAmountDiscount {
    if (_selectedVariant != null) {
      final dt = ApiProduct.getVariantDiscountType(_selectedVariant!);
      final da = ApiProduct.getVariantDiscountAmount(_selectedVariant!);
      if (dt == 'price' || dt == 'amount') return true;
      if (da != null && da > 0) {
        final dp = ApiProduct.getVariantDiscountPercent(_selectedVariant!);
        if (dp == null || dp == 0) return true;
      }
    }
    return widget.product.isAmountDiscount;
  }

  double get _effectiveDiscountAmount {
    if (_selectedVariant != null) {
      final da = ApiProduct.getVariantDiscountAmount(_selectedVariant!);
      if (da != null && da > 0) return da;
    }
    return widget.product.discountAmount;
  }

  /// Calculates final payable price, display MRP (strikethrough), and savings
  /// taking into account product-level discount and shop-level store discount.
  Map<String, dynamic> _calculateEffectivePricing() {
    final basePrice = _effectivePrice;
    final mrp = _effectiveMrp;
    final isAmount = _effectiveIsAmountDiscount;
    final prodDiscAmount = _effectiveDiscountAmount;
    final prodDiscPercent = _effectiveProductDiscountPercent ?? 0.0;
    final storeDiscPercent = widget.shop.storeDiscountPercent;

    // Product discount reduces the base price (Rule 2 & 3: Discount reduces selling price)
    final double prodDiscountAmt;
    if (isAmount && prodDiscAmount > 0) {
      prodDiscountAmt = math.min(basePrice, prodDiscAmount);
    } else if (prodDiscPercent > 0) {
      prodDiscountAmt = basePrice * (prodDiscPercent / 100.0);
    } else {
      prodDiscountAmt = 0.0;
    }
    final afterProdPrice = basePrice - prodDiscountAmt;

    // Store discount (if any) reduces further
    final storeDiscountAmt = storeDiscPercent > 0 ? (afterProdPrice * (storeDiscPercent / 100.0)) : 0.0;
    final finalPrice = math.max(0.0, afterProdPrice - storeDiscountAmt);

    // Strikethrough price (original price or MRP if MRP > basePrice)
    final double? strikethroughPrice = (mrp != null && mrp > finalPrice)
        ? mrp
        : ((prodDiscountAmt > 0 || storeDiscPercent > 0) && basePrice > finalPrice ? basePrice : null);

    final bool hasDiscount = strikethroughPrice != null && strikethroughPrice > finalPrice;
    final double savedAmt = hasDiscount ? (strikethroughPrice - finalPrice) : 0.0;
    final int savedPercent = hasDiscount && strikethroughPrice > 0
        ? (((strikethroughPrice - finalPrice) / strikethroughPrice) * 100).round()
        : 0;

    return {
      'basePrice': basePrice,
      'finalPrice': finalPrice,
      'strikethroughPrice': strikethroughPrice,
      'hasDiscount': hasDiscount,
      'savedAmount': savedAmt,
      'discountPercent': savedPercent,
      'isAmountDiscount': isAmount,
      'prodDiscountAmount': prodDiscountAmt,
      'prodDiscountPercent': prodDiscPercent,
      'storeDiscountPercent': storeDiscPercent,
    };
  }

  double? get _effectiveMrp {
    if (_selectedVariant != null) {
      final vm = ApiProduct.getVariantMrp(_selectedVariant!);
      if (vm != null && vm > 0) return vm;
    }
    return widget.product.mrp;
  }

  double get _effectiveStock {
    if (_selectedVariant != null) {
      return ApiProduct.getVariantStock(_selectedVariant!, haveTracking: widget.product.haveTracking);
    }
    if (widget.product.batches.isNotEmpty) {
      double batchStockSum = 0;
      for (final b in widget.product.batches) {
        final bStock = b['stock_infos'] is Map ? b['stock_infos'] as Map : {};
        if (bStock.containsKey('available_stocks') && bStock['available_stocks'] != null) {
          batchStockSum += (bStock['available_stocks'] as num?)?.toDouble() ?? 0;
        } else if (bStock.containsKey('physical_stocks') && bStock['physical_stocks'] != null) {
          batchStockSum += (bStock['physical_stocks'] as num?)?.toDouble() ?? 0;
        } else if (b['available_qty'] != null) {
          batchStockSum += (b['available_qty'] as num?)?.toDouble() ?? 0;
        } else if (b['stock'] != null) {
          batchStockSum += (b['stock'] as num?)?.toDouble() ?? 0;
        }
      }
      if (batchStockSum > 0) return batchStockSum;
    }
    return widget.product.availableQty;
  }

  bool get _effectiveInStock => !widget.product.haveTracking || _effectiveStock > 0;

  String? get _effectiveBatchId {
    if (_selectedBatchId != null) return _selectedBatchId;
    final v = _selectedVariant;
    if (v != null && v['batch_infos'] is List && (v['batch_infos'] as List).isNotEmpty) {
      for (final b in (v['batch_infos'] as List)) {
        if (b is Map && b['id'] != null) {
          return b['id'].toString();
        }
      }
    }
    if (widget.product.batches.isNotEmpty) {
      return widget.product.batches.first['id']?.toString();
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════
  // VARIANT HUMANIZER
  // ═══════════════════════════════════════════════════════════════════

  String _humanizeVariant(Map<String, dynamic> variant) {
    // 1. Check structured attributes
    if (variant['attributes'] is Map && (variant['attributes'] as Map).isNotEmpty) {
      final parts = <String>[];
      (variant['attributes'] as Map).forEach((k, val) {
        if (val != null && val.toString().trim().isNotEmpty) {
          parts.add(_formatAttribute(k.toString(), val.toString()));
        }
      });
      if (parts.isNotEmpty) return parts.join(' • ');
    }

    // 2. Check type_infos
    if (variant['type_infos'] is Map && (variant['type_infos'] as Map).isNotEmpty) {
      final parts = <String>[];
      (variant['type_infos'] as Map).forEach((k, val) {
        if (val != null && val.toString().trim().isNotEmpty) {
          parts.add(_formatAttribute(k.toString(), val.toString()));
        }
      });
      if (parts.isNotEmpty) return parts.join(' • ');
    }

    // 3. Parse raw string (e.g. "variant : ram : 8" -> "8 GB RAM")
    String raw = (variant['name'] ?? variant['title'] ?? variant['label'] ?? '').toString().trim();
    if (raw.isEmpty) return 'Standard Option';

    // Strip technical prefixes
    raw = raw.replaceAll(RegExp(r'^(variant|varient|option|item)\s*[:\-]\s*', caseSensitive: false), '');

    if (raw.contains(':')) {
      final segments = raw.split(':').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      if (segments.length == 2) {
        return _formatAttribute(segments[0], segments[1]);
      } else if (segments.length > 2) {
        final formatted = <String>[];
        for (int i = 0; i < segments.length - 1; i += 2) {
          formatted.add(_formatAttribute(segments[i], segments[i + 1]));
        }
        if (segments.length.isOdd) {
          formatted.add(segments.last);
        }
        return formatted.join(' • ');
      }
    }

    if (raw.contains('/')) {
      return raw.split('/').map((s) => _cleanWord(s.trim())).join(' / ');
    }

    return _cleanWord(raw);
  }

  String _formatAttribute(String key, String value) {
    final k = key.trim().toLowerCase();
    final v = value.trim();
    if (k.isEmpty) return v;
    if (v.isEmpty) return key;

    if (k == 'ram') {
      final isNum = RegExp(r'^\d+$').hasMatch(v);
      return isNum ? '$v GB RAM' : (v.toLowerCase().contains('ram') ? v.toUpperCase() : '$v RAM');
    }
    if (k == 'storage' || k == 'rom' || k == 'memory') {
      final isNum = RegExp(r'^\d+$').hasMatch(v);
      return isNum ? '$v GB Storage' : (v.toLowerCase().contains('gb') || v.toLowerCase().contains('tb') ? v.toUpperCase() : '$v Storage');
    }
    if (k == 'size') {
      return 'Size ${v.toUpperCase()}';
    }
    if (k == 'weight' || k == 'volume' || k == 'qty') {
      return v;
    }
    if (k == 'color' || k == 'colour') {
      return _cleanWord(v);
    }

    final capKey = k[0].toUpperCase() + k.substring(1);
    if (v.toLowerCase().contains(k)) return _cleanWord(v);
    return '$v $capKey';
  }

  String _cleanWord(String str) {
    if (str.isEmpty) return str;
    return str.split(' ').map((w) {
      if (w.isEmpty) return '';
      final upper = w.toUpperCase();
      if (['RAM', 'ROM', 'XL', 'XXL', 'XS', 'GB', 'TB', 'MB', 'ML', 'KG', 'GM'].contains(upper)) {
        return upper;
      }
      return w[0].toUpperCase() + w.substring(1).toLowerCase();
    }).join(' ');
  }

  // ═══════════════════════════════════════════════════════════════════
  // MAIN BUILD
  // ═══════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    final product = widget.product;

    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            // Scrollable Content
            CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildGalleryHeader(),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildProductIdentity(product),
                        if (product.variants.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildVariantSelector(product),
                        ],
                        if (product.description != null && product.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildDescriptionCard(product.description!.trim()),
                        ],
                        if (product.additionalDetails.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildAdditionalInfoCard(product.additionalDetails),
                        ],
                        const SizedBox(height: 16),
                        _buildReturnPolicyCard(product),
                        _buildSpecificationsCard(product),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Top Floating Navigation Bar
            _buildTopActionBar(),

            // Sticky Bottom Purchase Bar
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _buildStickyPurchaseBar(product),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 1. PRODUCT IMAGE GALLERY
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildGalleryHeader() {
    final images = _images;
    final screenWidth = MediaQuery.of(context).size.width;
    final galleryHeight = screenWidth * 0.88; // Balanced 1:1.1 proportion, never overly tall

    return SliverToBoxAdapter(
      child: Container(
        color: AppTheme.white,
        child: Column(
          children: [
            SizedBox(
              height: galleryHeight,
              width: double.infinity,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // PageView Gallery
                  if (images.isNotEmpty)
                    PageView.builder(
                      controller: _pageController,
                      itemCount: images.length,
                      onPageChanged: (index) {
                        setState(() => _currentImageIndex = index);
                      },
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(24, 60, 24, 20),
                          child: Hero(
                            tag: 'product-${widget.product.id}-$index',
                            child: CachedNetworkImage(
                              imageUrl: images[index],
                              fit: BoxFit.contain,
                              placeholder: (_, __) => Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.primaryBlue.withValues(alpha: 0.6),
                                  ),
                                ),
                              ),
                              errorWidget: (_, __, ___) => _buildFallbackImage(),
                            ),
                          ),
                        );
                      },
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: _buildFallbackImage(),
                    ),

                  // Subtle Page Pill Indicator
                  if (images.length > 1)
                    Positioned(
                      bottom: 14,
                      right: 18,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.textPrimary.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          '${_currentImageIndex + 1} / ${images.length}',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Thumbnail Strip for Multi-Image Products
            if (images.length > 1)
              Container(
                height: 56,
                padding: const EdgeInsets.only(bottom: 12),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final isSelected = i == _currentImageIndex;
                    return GestureDetector(
                      onTap: () {
                        _pageController.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryBlue : AppTheme.veryLightGray,
                            width: isSelected ? 2 : 1,
                          ),
                          color: AppTheme.white,
                        ),
                        padding: const EdgeInsets.all(3),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(7),
                          child: CachedNetworkImage(
                            imageUrl: images[i],
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => const Icon(LucideIcons.image, size: 16, color: AppTheme.textTertiary),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

            const Divider(height: 1, color: AppTheme.veryLightGray),
          ],
        ),
      ),
    );
  }

  Widget _buildFallbackImage() {
    return Center(
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: AppTheme.bgSecondary,
          shape: BoxShape.circle,
          border: Border.all(color: AppTheme.veryLightGray),
        ),
        child: const Icon(LucideIcons.package2, size: 44, color: AppTheme.textTertiary),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // TOP FLOATING ACTION BAR
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildTopActionBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Back Button
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppTheme.white.withValues(alpha: 0.94),
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.veryLightGray),
                  boxShadow: AppTheme.shadowSmall,
                ),
                child: const Icon(LucideIcons.arrowLeft, color: AppTheme.textPrimary, size: 18),
              ),
            ),

            // Right Actions: Storefront & Favorite
            Row(
              children: [
                // Storefront shortcut
                GestureDetector(
                  onTap: _navigateToShop,
                  child: Container(
                    width: 40,
                    height: 40,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.white.withValues(alpha: 0.94),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.veryLightGray),
                      boxShadow: AppTheme.shadowSmall,
                    ),
                    child: const Icon(LucideIcons.store, color: AppTheme.textPrimary, size: 18),
                  ),
                ),

                // Favorite Button
                Consumer2<FavoritesApiProvider, AuthProvider>(
                  builder: (context, favorites, auth, _) {
                    final isFav = favorites.isProductFavorited(widget.product.id);
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        if (auth.userId != null) {
                          favorites.toggleProductFavorite(auth.userId!, widget.product.id);
                        } else {
                          SnackbarUtil.showError(context, 'Please sign in to save favourites');
                        }
                      },
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppTheme.white.withValues(alpha: 0.94),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.veryLightGray),
                          boxShadow: AppTheme.shadowSmall,
                        ),
                        child: Icon(
                          isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          color: isFav ? AppTheme.errorRed : AppTheme.textPrimary,
                          size: 20,
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 2. PRODUCT IDENTITY & PRICING
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildProductIdentity(ApiProduct product) {
    final pricing = _calculateEffectivePricing();
    final effectivePrice = pricing['finalPrice'] as double;
    final displayMrp = pricing['strikethroughPrice'] as double?;
    final hasDiscount = pricing['hasDiscount'] as bool;
    final savedAmount = pricing['savedAmount'] as double;
    final discountPercent = pricing['discountPercent'] as int;
    final isAmountDiscount = pricing['isAmountDiscount'] as bool? ?? false;
    final prodDiscountAmount = pricing['prodDiscountAmount'] as double? ?? 0.0;
    final storeDiscount = pricing['storeDiscountPercent'] as double;
    final prodDiscount = pricing['prodDiscountPercent'] as double;
    final inStock = _effectiveInStock;
    final stock = _effectiveStock;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.veryLightGray),
        boxShadow: AppTheme.shadowSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Category Tag (only when available)
          if (product.category != null && product.category!.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.bgSecondary,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppTheme.veryLightGray),
                    ),
                    child: Text(
                      product.category!.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Product Name
          Text(
            product.name,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 8),

          // Tappable Shop Identity Row
          GestureDetector(
            onTap: _navigateToShop,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.bgSecondary,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.veryLightGray),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.store, size: 13, color: AppTheme.primaryBlue),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      widget.shop.name,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (widget.shop.isVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(Icons.verified, size: 13, color: AppTheme.primary),
                  ],
                  const SizedBox(width: 6),
                  const Icon(LucideIcons.chevronRight, size: 14, color: AppTheme.textSecondary),
                ],
              ),
            ),
          ),
          if (widget.shop.isVacationMode) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Row(
                children: [
                  const Icon(LucideIcons.palmtree, size: 16, color: AppTheme.primaryDark),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.shop.vacationMessage?.isNotEmpty == true
                          ? widget.shop.vacationMessage!
                          : 'Store is temporarily on vacation. Orders are currently paused.',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),
          const Divider(height: 1, color: AppTheme.veryLightGray),
          const SizedBox(height: 16),

          // Price & Stock Status Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Price block
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '₹${effectivePrice.toStringAsFixed(effectivePrice.truncateToDouble() == effectivePrice ? 0 : 2)}',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                      if (product.unit != null && product.unit!.trim().isNotEmpty) ...[
                        const SizedBox(width: 4),
                        Text(
                          '/ ${product.unit}',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textTertiary,
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (hasDiscount && displayMrp != null) ...[
                    const SizedBox(height: 5),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(
                          '₹${displayMrp.toStringAsFixed(displayMrp.truncateToDouble() == displayMrp ? 0 : 2)}',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            color: AppTheme.textTertiary,
                            decoration: TextDecoration.lineThrough,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(LucideIcons.tag, size: 12, color: Color(0xFF15803D)),
                              const SizedBox(width: 4),
                              Text(
                                isAmountDiscount && prodDiscountAmount > 0
                                    ? 'You Save ₹${savedAmount.toStringAsFixed(savedAmount.truncateToDouble() == savedAmount ? 0 : 2)} (₹${prodDiscountAmount.toStringAsFixed(prodDiscountAmount.truncateToDouble() == prodDiscountAmount ? 0 : 2)} OFF)'
                                    : 'You Save ₹${savedAmount.toStringAsFixed(savedAmount.truncateToDouble() == savedAmount ? 0 : 2)} ($discountPercent% OFF)',
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (storeDiscount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.softPeach,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                            ),
                            child: Text(
                              'Store Offer: ${storeDiscount.toStringAsFixed(0)}% OFF',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),

              // Stock Status Pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: inStock ? AppTheme.successBg : AppTheme.errorBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: inStock
                        ? AppTheme.successGreen.withValues(alpha: 0.25)
                        : AppTheme.errorRed.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      inStock ? LucideIcons.checkCircle : LucideIcons.alertCircle,
                      size: 13,
                      color: inStock ? AppTheme.successGreen : AppTheme.errorRed,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      !inStock
                          ? 'Out of Stock'
                          : (product.haveTracking && stock > 0 && stock <= 5
                              ? 'Only ${stock.toStringAsFixed(0)} left'
                              : 'In Stock'),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: inStock ? AppTheme.successGreen : AppTheme.errorRed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 3. VARIANT & OPTION SELECTION
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildVariantSelector(ApiProduct product) {
    final variants = product.variants;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.veryLightGray),
        boxShadow: AppTheme.shadowSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Select Option',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Text(
                '${variants.length} available',
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 12,
                  color: AppTheme.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Clean selectable option cards
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: variants.map((v) {
              final id = v['id']?.toString();
              final isSelected = _selectedVariantId == id;
              final humanLabel = _humanizeVariant(v);
              final vPrice = ApiProduct.getVariantPrice(v);
              final vStock = ApiProduct.getVariantStock(v, haveTracking: product.haveTracking);
              final hasStock = !product.haveTracking || vStock > 0;

              return GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedVariantId = id;
                    _qty = 1;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppTheme.skyBlue
                        : (hasStock ? AppTheme.white : AppTheme.bgSecondary),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    border: Border.all(
                      color: isSelected
                          ? AppTheme.primaryBlue
                          : (hasStock ? AppTheme.veryLightGray : AppTheme.bgTertiary),
                      width: isSelected ? 1.5 : 1,
                    ),
                    boxShadow: isSelected ? AppTheme.shadowSmall : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            humanLabel,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                              color: isSelected
                                  ? AppTheme.textPrimary
                                  : (hasStock ? AppTheme.textPrimary : AppTheme.textTertiary),
                            ),
                          ),
                          if (isSelected) ...[
                            const SizedBox(width: 6),
                            const Icon(Icons.check_circle_rounded, size: 14, color: AppTheme.primaryBlue),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (vPrice > 0)
                            Text(
                              '₹${vPrice.toStringAsFixed(0)}',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? AppTheme.primaryBlue
                                    : (hasStock ? AppTheme.textSecondary : AppTheme.textTertiary),
                              ),
                            ),
                          if (!hasStock) ...[
                            if (vPrice > 0)
                              const Text(' · ', style: TextStyle(fontSize: 10, color: AppTheme.errorRed)),
                            const Text(
                              'Out of stock',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.errorRed,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 4. FULFILLMENT & DELIVERY PROMISE
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildFulfillmentCard() {
    final shop = widget.shop;
    final hasDelivery = shop.hasDelivery;
    final loc = context.watch<LocationProvider>();
    final distance = const DeliveryEligibilityService().distanceTo(shop, loc.latitude, loc.longitude);
    final cart = context.watch<ApiCartProvider>();
    final label = const DeliveryEligibilityService().storeFee(shop, distance, cart.shopId == shop.id ? cart.subtotal : 0);
    final locationLabel = shop.city.isNotEmpty ? shop.city : (shop.displayAddress.isNotEmpty ? shop.displayAddress.split(',').first : 'Local');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.veryLightGray),
        boxShadow: AppTheme.shadowSmall,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: hasDelivery ? AppTheme.successBg : AppTheme.bgSecondary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              hasDelivery ? LucideIcons.truck : LucideIcons.store,
              size: 18,
              color: hasDelivery ? AppTheme.successGreen : AppTheme.primaryBlue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasDelivery ? 'Delivery' : 'Store Pickup Only',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  hasDelivery
                      ? label
                      : 'Collect in store at $locationLabel',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 5. EXPANDABLE DESCRIPTION
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildDescriptionCard(String description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.veryLightGray),
        boxShadow: AppTheme.shadowSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'About this item',
            style: TextStyle(
              fontFamily: 'Outfit',
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            description,
            style: const TextStyle(
              fontFamily: 'Outfit',
              fontSize: 13.5,
              color: AppTheme.textSecondary,
              height: 1.5,
            ),
            maxLines: _isDescriptionExpanded ? null : 4,
            overflow: _isDescriptionExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
          ),
          if (description.length > 180) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                setState(() => _isDescriptionExpanded = !_isDescriptionExpanded);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _isDescriptionExpanded ? 'Read Less' : 'Read More',
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryBlue,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _isDescriptionExpanded ? LucideIcons.chevronUp : LucideIcons.chevronDown,
                    size: 14,
                    color: AppTheme.primaryBlue,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAdditionalInfoCard(List<Map<String, String>> details) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF3F4F6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(LucideIcons.listChecks, size: 16, color: AppTheme.primaryBlue),
              SizedBox(width: 8),
              Text(
                'Additional Information',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...details.map((item) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      item['title'] ?? '',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      item['content'] ?? '',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 6. RETURN & REFUND POLICY
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildReturnPolicyCard(ApiProduct product) {
    final policy = ReturnPolicyInfo.resolve(product: product, shop: widget.shop);

    final isNonReturnable = !policy.isReturnable;
    final iconColor = isNonReturnable
        ? const Color(0xFFE11D48)
        : (policy.isExchangeOnly ? AppTheme.primaryDark : AppTheme.primaryBlue);
    final iconBgColor = isNonReturnable
        ? const Color(0xFFFFE4E6)
        : (policy.isExchangeOnly ? AppTheme.softPeach : AppTheme.skyBlue);
    final cardIcon = isNonReturnable
        ? LucideIcons.shieldAlert
        : (policy.isExchangeOnly ? LucideIcons.refreshCw : LucideIcons.shieldCheck);

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppTheme.veryLightGray),
        boxShadow: AppTheme.shadowSmall,
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          iconColor: iconColor,
          collapsedIconColor: AppTheme.textSecondary,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(cardIcon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            policy.title,
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (policy.isOverridden) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: AppTheme.softPeach,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Special Item Rule',
                              style: TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (policy.subtitle != null && policy.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        policy.subtitle!,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        isNonReturnable ? LucideIcons.ban : LucideIcons.rotateCcw,
                        size: 15,
                        color: isNonReturnable ? const Color(0xFFE11D48) : AppTheme.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          policy.details,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isNonReturnable ? const Color(0xFFFFF1F2) : AppTheme.bgSecondary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isNonReturnable ? const Color(0xFFFECDD3) : AppTheme.veryLightGray,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          isNonReturnable ? LucideIcons.info : LucideIcons.badgeCheck,
                          size: 16,
                          color: isNonReturnable ? const Color(0xFFE11D48) : AppTheme.primaryBlue,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            policy.refundText,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12.5,
                              color: isNonReturnable ? const Color(0xFF9F1239) : AppTheme.textPrimary,
                              height: 1.45,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 7. SPECIFICATIONS & ADDITIONAL INFO
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildSpecificationsCard(ApiProduct product) {
    final specs = <MapEntry<String, String>>[];
    final seenKeys = <String>{};

    // System/internal response keys to never display in the customer-facing card
    const ignoredSubstrings = [
      'barcode',
      'sku',
      'unit',
      'price',
      'mrp',
      'cost',
      'brand',
      'image',
      'active',
      'stock',
      'discount',
      'alert',
      'variant',
      'varient',
      'policy',
      'refund',
      'return',
      'location',
      'tracking',
      'inventory',
      'quantity',
      'created',
      'updated',
      'offer',
      'reorder',
      'status',
      'gst',
      'tax',
    ];

    const exactIgnoredKeys = {
      'id',
      'productid',
      'shopid',
      'categoryid',
      'userid',
      'uiid',
      'uuid',
      'name',
      'title',
      'description',
      'typeinfos',
      'additionalinfos',
      'customfields',
      'values',
      'value',
      'fields',
      'field',
      'custom_fields',
      'additional_fields',
      'additionalfields',
      'field_values',
      'fieldvalues',
      'field_id',
      'fieldid',
      'field_ids',
      'fieldids',
      'key',
      'keys',
      'additionaldetails',
    };

    final uuidRegex = RegExp(r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}');

    // Product-specific additional details (from Digital Store)
    final dynamic addDetails = product.additionalInfos?['additional_details'] ??
        (product.customFields != null ? product.customFields!['additional_details'] : null);
    if (addDetails != null) {
      if (addDetails is List) {
        for (final item in addDetails) {
          if (item is Map) {
            final title = (item['title'] ?? item['name'] ?? item['key'] ?? '').toString().trim();
            final content = (item['content'] ?? item['value'] ?? '').toString().trim();
            if (title.isNotEmpty && content.isNotEmpty) {
              specs.add(MapEntry(title, content));
              seenKeys.add(title.toLowerCase());
              seenKeys.add(title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''));
            }
          }
        }
      } else if (addDetails is Map) {
        for (final entry in addDetails.entries) {
          final title = entry.key.toString().trim();
          final content = entry.value.toString().trim();
          if (title.isNotEmpty && content.isNotEmpty) {
            specs.add(MapEntry(title, content));
            seenKeys.add(title.toLowerCase());
            seenKeys.add(title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), ''));
          }
        }
      }
    }

    if (product.customFields != null) {
      for (final entry in product.customFields!.entries) {
        final rawKey = entry.key.trim();
        if (rawKey.isEmpty) continue;

        // 1. Filter out clumsy UUID keys or keys containing UUIDs/long hex IDs
        if (uuidRegex.hasMatch(rawKey)) continue;

        final cleanKey = rawKey.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
        if (cleanKey.isEmpty) continue;
        if (RegExp(r'^[0-9a-fA-F]{24,}$').hasMatch(cleanKey)) continue;

        // 2. Filter out raw keys matching exact ignored keys or containing ignored substrings
        if (exactIgnoredKeys.contains(cleanKey) ||
            exactIgnoredKeys.contains(rawKey.toLowerCase()) ||
            ignoredSubstrings.any((sub) => cleanKey.contains(sub))) {
          continue;
        }

        // 3. Validate value: skip null, empty, boolean, lists, maps, or stringified empty/null/false/JSON objects
        final rawVal = entry.value;
        if (rawVal == null) continue;
        if (rawVal is bool) continue;
        if (rawVal is List || rawVal is Map) continue;

        final val = rawVal.toString().trim();
        final lowerVal = val.toLowerCase();
        if (val.isEmpty ||
            val == '[]' ||
            val == '{}' ||
            val.startsWith('[{') ||
            val.startsWith('{"') ||
            val.startsWith('{') ||
            (val.startsWith('[') && val.endsWith(']')) ||
            val.contains('field_id') ||
            val.contains('field_name') ||
            val.contains('field_value') ||
            uuidRegex.hasMatch(val) ||
            lowerVal == 'null' ||
            lowerVal == 'none' ||
            lowerVal == 'false' ||
            lowerVal == 'true' ||
            lowerVal.startsWith('http://') ||
            lowerVal.startsWith('https://')) {
          continue;
        }

        // 4. Format the key nicely as a title
        final formattedKey = rawKey
            .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
            .replaceAll(RegExp(r'[_\-]+'), ' ')
            .trim();

        final label = formattedKey
            .split(RegExp(r'\s+'))
            .where((w) => w.isNotEmpty)
            .map((w) => w[0].toUpperCase() + (w.length > 1 ? w.substring(1).toLowerCase() : ''))
            .join(' ');

        if (label.isEmpty) continue;

        // 5. Ensure fields are deduplicated (case-insensitively on normalized key name)
        final normalizedKey = label.toLowerCase();
        if (seenKeys.contains(normalizedKey) || seenKeys.contains(cleanKey)) {
          continue;
        }
        seenKeys.add(normalizedKey);
        seenKeys.add(cleanKey);

        specs.add(MapEntry(label, val));
      }
    }

    if (specs.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          border: Border.all(color: AppTheme.veryLightGray),
          boxShadow: AppTheme.shadowSmall,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Product Details',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Column(
              children: specs.asMap().entries.map((item) {
                final idx = item.key;
                final entry = item.value;
                final isLast = idx == specs.length - 1;

                return Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          entry.key,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          entry.value,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 13,
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // 8. STICKY PURCHASE BAR
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildStickyPurchaseBar(ApiProduct product) {
    return Consumer<ApiCartProvider>(
      builder: (context, cart, _) {
        final inCart = cart.isVariantInCart(product.id, _selectedVariantId, _effectiveBatchId);
        final currentCartQty = inCart
            ? cart.quantityOf(product.id, variantId: _selectedVariantId, batchId: _effectiveBatchId)
            : _qty;
        final isAdding = cart.state == CartState.adding && cart.addingProductId == product.id;
        final inStock = _effectiveInStock;
        final maxStock = product.haveTracking ? _effectiveStock.round() : 999;
        final canIncrement = currentCartQty < maxStock;
        final pricing = _calculateEffectivePricing();
        final unitPrice = pricing['finalPrice'] as double;
        final buttonPrice = (unitPrice * _qty).toStringAsFixed(unitPrice.truncateToDouble() == unitPrice ? 0 : 2);

        return Container(
          decoration: BoxDecoration(
            color: AppTheme.white,
            border: const Border(top: BorderSide(color: AppTheme.veryLightGray, width: 1)),
            boxShadow: [
              BoxShadow(
                color: AppTheme.textPrimary.withValues(alpha: 0.08),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Row(
                  children: [
                    // Quantity Stepper
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppTheme.bgSecondary,
                        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                        border: Border.all(color: AppTheme.veryLightGray),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStepperBtn(
                            icon: LucideIcons.minus,
                            enabled: inCart ? (currentCartQty > 0) : (_qty > 1),
                            onTap: () async {
                              HapticFeedback.selectionClick();
                              if (inCart) {
                                if (currentCartQty > 0) {
                                  await cart.updateQuantityByProduct(
                                    product: product,
                                    shopId: widget.shop.id,
                                    newQty: currentCartQty - 1,
                                    variantId: _selectedVariantId,
                                    batchId: _effectiveBatchId,
                                  );
                                }
                              } else {
                                if (_qty > 1) setState(() => _qty--);
                              }
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Text(
                              '$currentCartQty',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          _buildStepperBtn(
                            icon: LucideIcons.plus,
                            enabled: inStock && canIncrement,
                            onTap: () async {
                              HapticFeedback.selectionClick();
                              if (!canIncrement) {
                                SnackbarUtil.showError(context, 'Only $maxStock available in stock');
                                return;
                              }
                              if (inCart) {
                                await cart.updateQuantityByProduct(
                                  product: product,
                                  shopId: widget.shop.id,
                                  newQty: currentCartQty + 1,
                                  variantId: _selectedVariantId,
                                  batchId: _effectiveBatchId,
                                );
                              } else {
                                setState(() => _qty++);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Primary Purchase Button
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton(
                          onPressed: (!inStock || isAdding || widget.shop.isVacationMode || !widget.shop.isOpen)
                              ? null
                              : () async {
                                  HapticFeedback.mediumImpact();
                                  if (inCart) {
                                    // Go to checkout
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ApiCheckoutPage(shop: widget.shop),
                                      ),
                                    );
                                    return;
                                  }

                                  // Add to cart
                                  await cart.addItem(
                                    product: product,
                                    shopId: widget.shop.id,
                                    qty: _qty.toDouble(),
                                    variantId: _selectedVariantId,
                                    batchId: _effectiveBatchId,
                                  );

                                  if (context.mounted) {
                                    SnackbarUtil.showSuccess(
                                      context,
                                      '${product.name} added to cart',
                                      imageUrl: product.primaryImage,
                                    );
                                    setState(() => _qty = 1);
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: (widget.shop.isVacationMode || !widget.shop.isOpen)
                                ? AppTheme.textTertiary
                                : (inCart ? AppTheme.successGreen : AppTheme.primaryBlue),
                            foregroundColor: AppTheme.white,
                            disabledBackgroundColor: AppTheme.bgTertiary,
                            disabledForegroundColor: AppTheme.textTertiary,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                            ),
                          ),
                          child: isAdding
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      widget.shop.isVacationMode
                                          ? LucideIcons.palmtree
                                          : (inCart
                                              ? LucideIcons.check
                                              : (inStock ? LucideIcons.shoppingBag : LucideIcons.alertCircle)),
                                      size: 17,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        widget.shop.isVacationMode
                                            ? 'Store on Vacation • Orders Paused'
                                            : (!widget.shop.isOpen
                                                ? 'Store Closed'
                                                : (!inStock
                                                    ? 'Out of Stock'
                                                    : (inCart
                                                        ? 'View Cart'
                                                        : 'Add to Cart • ₹$buttonPrice'))),
                                        style: const TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Active Cart Floating Pill (if cart has items from this store)
              if (cart.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => ApiCheckoutPage(shop: widget.shop)),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: const BoxDecoration(
                      color: AppTheme.textPrimary,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(LucideIcons.shoppingBag, size: 16, color: AppTheme.primaryBlue),
                            const SizedBox(width: 8),
                            Text(
                              '${cart.itemCount} item${cart.itemCount > 1 ? 's' : ''} in cart',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              '₹${cart.subtotal.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(LucideIcons.arrowRight, size: 15, color: AppTheme.primaryBlue),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStepperBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: 38,
        height: 48,
        color: Colors.transparent,
        child: Center(
          child: Icon(
            icon,
            size: 15,
            color: enabled ? AppTheme.textPrimary : AppTheme.textTertiary,
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // NAVIGATION HELPERS
  // ═══════════════════════════════════════════════════════════════════

  void _navigateToShop() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ApiShopDetailsPage(shop: widget.shop),
      ),
    );
  }
}
