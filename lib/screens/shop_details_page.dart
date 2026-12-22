import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:ui';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/providers.dart';
import '../utils/snackbar_util.dart';
import '../theme/app_theme.dart';
import '../theme/app_constants.dart';
import '../widgets/product_bottom_sheet.dart';
import '../models/category_model.dart';
import '../widgets/category_widget.dart';
import 'product_detail_page.dart';
import '../models/review_provider.dart';
import '../core/models/review_model.dart';
import '../models/profile_provider.dart';
import '../models/auth_provider.dart';

class ShopDetailsPage extends StatefulWidget {
  final Map<String, dynamic> store;
  final String? heroTag;

  const ShopDetailsPage({super.key, required this.store, this.heroTag});

  @override
  State<ShopDetailsPage> createState() => _ShopDetailsPageState();
}

class _ShopDetailsPageState extends State<ShopDetailsPage> {
  bool _isFollowing = false;
  late final ScrollController _scrollController;
  int _selectedCategory = 0;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _reviewSearchController = TextEditingController();
  String _searchQuery = '';
  String _reviewSearchQuery = '';
  int? _selectedStarFilter;
  String? _expandedCategoryTitle;
  late List<String> _storeImages;
  int _currentImageIndex = 0;
  Timer? _imageTimer;
  bool _showCartBar = false;
  Timer? _cartBarTimer;
  bool _hasSeenPopup = false; // false = first visit (show dialog), true = returning (show inline)

  // ── Product Bottom Sheet ──────────────────────────────────────────────
  final ProductSheetController _sheetController = ProductSheetController();
  final GlobalKey _announcementsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _storeImages = [
      _storeImage,
      "https://images.unsplash.com/photo-1578916171728-46686eac8d58?auto=format&fit=crop&q=80&w=1000",
      "https://images.unsplash.com/photo-1604719312566-8912e9227c6a?auto=format&fit=crop&q=80&w=1000"
    ];
    
    _imageTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) {
        setState(() {
          _currentImageIndex = (_currentImageIndex + 1) % _storeImages.length;
        });
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _checkAndShowPopups(context);
        context.read<ReviewProvider>().fetchShopReviews(_storeId);
      }
    });
  }

  @override
  void dispose() {
    _imageTimer?.cancel();
    _cartBarTimer?.cancel();
    _searchController.dispose();
    _reviewSearchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _allProducts => [
    ..._productSections[0],
    ..._productSections[1],
  ];

  List<Map<String, dynamic>> _filteredProducts(int categoryIndex) {
    final query = _searchQuery.toLowerCase();
    final categoryName = _categories[categoryIndex];
    return _allProducts.where((p) {
      final matchesQuery = query.isEmpty ||
          (p['name'] as String).toLowerCase().contains(query);
      final matchesCategory = categoryIndex == 0 ||
          (p['category'] as String?) == categoryName;
      return matchesQuery && matchesCategory;
    }).toList();
  }

  final List<String> _categories = [
    'All Items',
    'Fresh Fruits',
    'Vegetables',
    'Dairy & Eggs',
  ];

  List<List<Map<String, dynamic>>> get _productSections => [
    [
      {"name": "Red Apples", "weight": "Approx. 1kg", "price": 140.0, "image": "https://images.unsplash.com/photo-1619546813926-a78fa6372cd2?q=80&w=1000", "category": "Fresh Fruits", "description": "Crisp red apples selected by the retailer for daily fruit boxes and family baskets."},
      {"name": "Bananas", "weight": "1 Bunch", "price": 200.0, "image": "https://images.unsplash.com/photo-1603833665858-e81b1c7e4460?q=80&w=1000", "tag": "BEST", "category": "Fresh Fruits", "description": "Naturally ripened banana bunches packed for same-day delivery."},
      {"name": "Oranges", "weight": "Pack of 6", "price": 100.0, "image": "https://images.unsplash.com/photo-1547514701-42782101795e?q=80&w=1000", "isSoldOut": true, "category": "Fresh Fruits", "description": "Juicy oranges packed as a family-size portion."},
    ],
    [
      {"name": "Farm Milk", "weight": "1 Gallon", "price": 50.0, "image": "https://images.unsplash.com/photo-1550583724-12770d8a6020?q=80&w=1000", "category": "Dairy & Eggs", "description": "Fresh dairy stock packed cold by the retailer before dispatch."},
      {"name": "Brown Eggs", "weight": "Dozen", "price": 10.0, "image": "https://images.unsplash.com/photo-1518562144247-5aa35d36746f?q=80&w=1000", "tag": "SALE", "category": "Dairy & Eggs", "description": "Brown eggs checked and packed as a dozen."},
      {"name": "Custom Butter Cake", "weight": "1 kg", "price": 650.0, "image": "https://images.unsplash.com/photo-1578985545062-69928b1d9587?q=80&w=1000", "category": "Bakery", "requiresPreOrder": true, "noticeHours": 24, "tag": "PRE-ORDER", "description": "Made-to-order butter cake baked fresh after confirmation. Best for tomorrow or weekend pickup/delivery."},
    ],
  ];

  String get _storeName => widget.store['name'] as String? ?? 'Store';
  String get _storeImage => widget.store['image'] as String? ?? '';
  String get _storeRating => (widget.store['rating'] ?? 4.5).toString();
  String get _storeTime => widget.store['time'] as String? ?? '30min';
  String get _storeId => widget.store['id'] as String? ?? '0';

  bool get _isVacationMode {
    final vMode = widget.store['vacation_mode'] ??
        widget.store['is_vacation_mode'] ??
        (widget.store['additional_infos'] is Map ? widget.store['additional_infos']['vacation_mode'] : null) ??
        (widget.store['vacation_infos'] is Map ? widget.store['vacation_infos']['enabled'] : null);
    return vMode == true;
  }

  String? get _vacationMessage {
    return widget.store['vacation_message'] as String? ??
        (widget.store['additional_infos'] is Map ? widget.store['additional_infos']['vacation_message'] as String? : null) ??
        (widget.store['vacation_infos'] is Map ? widget.store['vacation_infos']['message'] as String? : null);
  }

  String? get _expectedResumeDate {
    return widget.store['vacation_resume_date'] as String? ??
        widget.store['expected_resume_date'] as String? ??
        (widget.store['additional_infos'] is Map ? (widget.store['additional_infos']['vacation_resume_date'] ?? widget.store['additional_infos']['expected_resume_date']) as String? : null) ??
        (widget.store['vacation_infos'] is Map ? (widget.store['vacation_infos']['resume_date'] ?? widget.store['vacation_infos']['expected_resume_date']) as String? : null);
  }

  bool get _isVerified => widget.store['is_verified'] != false && widget.store['isVerified'] != false;
  List<Map<String, dynamic>> get _regularCustomers =>
      (widget.store['regularCustomers'] as List<dynamic>?)
          ?.cast<Map<String, dynamic>>() ??
      [
        {'name': 'Deepak', 'orders': 9},
        {'name': 'Priya', 'orders': 6},
        {'name': 'Arun', 'orders': 4},
        {'name': 'Nisha', 'orders': 3},
      ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1024;

    return PopScope(
      // Intercept back button: collapse the sheet first if expanded.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final consumed = _sheetController.handleBackPress();
        if (!consumed) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.bgPrimary,
        body: isDesktop
            ? _buildDesktopLayout(context)
            : _buildMobileLayout(context),
        bottomSheet: _buildFloatingCartBar(context),
      ),
    );
  }

  // ── Mobile: shop info as background, sheet overlaid on top ──────────
  Widget _buildMobileLayout(BuildContext context) {
    return Stack(
      children: [
        // Background: shop header info (fully scrollable).
        CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            _buildSliverAppBar(context),
            _buildShopInfoSliver(context),
            _buildBrowseProductsActionCard(context),
            _buildReviewsSection(context),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
        // Foreground: draggable product sheet docked at bottom of mobile.
        ProductBottomSheet(
          controller: _sheetController,
          shopName: _storeName,
          collapsedFraction: 0.11,
          midFraction: 0.55,
          expandedFraction: 0.93,
          categoryFilterHeight: 48.0,
          searchBarBuilder: (ctx, sheetState, onTap) =>
              _buildSheetSearchBar(ctx, onTap, sheetState: sheetState),
          categoryFilter: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: _buildCategoryChips(),
          ),
          contentBuilder: (ctx, scrollCtrl, sheetState) =>
              _buildProductSliver(ctx),
        ),
      ],
    );
  }

  SliverToBoxAdapter _buildBrowseProductsActionCard(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppTheme.xl, 0, AppTheme.xl, AppTheme.xl),
        child: GestureDetector(
          onTap: () => _sheetController.expandToHalf(),
          child: Container(
            padding: const EdgeInsets.all(AppTheme.lg),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryBlue.withOpacity(0.08),
                  AppTheme.bgSecondary,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(
                color: AppTheme.primaryBlue.withOpacity(0.2),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: AppTheme.primaryBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.shoppingBag,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppTheme.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Explore Products',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Swipe up or tap to browse all products',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryBlue.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    LucideIcons.chevronUp,
                    color: AppTheme.primaryBlue,
                    size: 18,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Desktop: traditional full-page layout ───────────────────────────
  Widget _buildDesktopLayout(BuildContext context) {
    return CustomScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      slivers: [
        _buildSliverAppBar(context),
        _buildShopInfoSliver(context),
        SliverAppBar(
          pinned: true,
          toolbarHeight: 160,
          backgroundColor: AppTheme.bgPrimary,
          elevation: 0,
          automaticallyImplyLeading: false,
          flexibleSpace: Padding(
            padding: const EdgeInsets.all(AppTheme.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSearchBar(context),
                const SizedBox(height: AppTheme.xl),
                _buildCategoryChips(),
              ],
            ),
          ),
        ),
        _buildProductSliver(context),
        _buildReviewsSection(context),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }

  // ── Shared shop info sliver (announcements, trending) ───────────────
  SliverToBoxAdapter _buildShopInfoSliver(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              key: _announcementsKey,
              child: _hasSeenPopup
                  ? _buildInlineOffersSection(context)
                  : _buildShopTrendingSection(context),
            ),
            if (_hasSeenPopup) ...[
              const SizedBox(height: AppTheme.xl),
              _buildShopTrendingSection(context),
            ],
            const SizedBox(height: AppTheme.xxl),
          ],
        ),
      ),
    );
  }

  // ── Product grid sliver used in both layouts ─────────────────────────
  SliverToBoxAdapter _buildProductSliver(BuildContext context) {
    final products = _filteredProducts(_selectedCategory);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.xl),
        child: products.isEmpty
            ? _buildEmptyProductState()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 0.72,
                      crossAxisSpacing: AppTheme.md,
                      mainAxisSpacing: AppTheme.md,
                    ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      return FadeInUp(
                        delay: Duration(milliseconds: 40 * index),
                        child: _buildProductCard(context, products[index]),
                      );
                    },
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildEmptyProductState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.xxxl),
      child: Center(
        child: Column(
          children: [
            Icon(LucideIcons.searchX,
                size: 48, color: AppTheme.textTertiary),
            const SizedBox(height: AppTheme.lg),
            Text(
              'No products found',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.sm),
            Text(
              'Try a different search or category',
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13,
                color: AppTheme.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Top Rating Summary Banner ──────────────────────────────────────────

  Widget _buildTopRatingSummaryBanner(BuildContext context) {
    return SliverToBoxAdapter(
      child: Consumer<ReviewProvider>(
        builder: (context, reviewProvider, _) {
          final provRating = reviewProvider.averageRatingForShop(_storeId);
          final provCount = reviewProvider.reviewCountForShop(_storeId);
          final fallbackRating = double.tryParse(_storeRating) ?? 0.0;
          final rating = provCount > 0 ? provRating : fallbackRating;
          final reviewCount = provCount > 0 ? provCount : 0;
          final starBreakdown = reviewProvider.starBreakdownForShop(_storeId);

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: AppTheme.xl, vertical: AppTheme.sm),
            padding: const EdgeInsets.all(AppTheme.lg),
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
                    const Row(
                      children: [
                        Icon(Icons.star_rounded, color: Color(0xFFF59E0B), size: 18),
                        SizedBox(width: 6),
                        Text(
                          'Store Ratings & Reviews',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _showReviewModal,
                      icon: const Icon(LucideIcons.edit3, size: 13, color: AppTheme.textPrimary),
                      label: const Text(
                        'Write a Review',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        backgroundColor: AppTheme.bgPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: AppTheme.veryLightGray),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Left: Score & Stars
                    Container(
                      width: 110,
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            rating > 0 ? rating.toStringAsFixed(1) : '0.0',
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 32,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                              height: 1.0,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(5, (index) {
                              final isFilled = index < rating.round();
                              return Icon(
                                isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                color: isFilled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                                size: 16,
                              );
                            }),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            reviewCount > 0 ? '$reviewCount reviews' : 'No reviews yet',
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 11.5,
                              color: AppTheme.textTertiary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Divider
                    Container(
                      width: 1,
                      height: 80,
                      color: AppTheme.veryLightGray,
                    ),
                    const SizedBox(width: 12),
                    // Right: Star breakdown bars (5 to 1)
                    Expanded(
                      child: Column(
                        children: [5, 4, 3, 2, 1].map((star) {
                          final count = starBreakdown[star] ?? 0;
                          final pct = reviewCount > 0 ? (count / reviewCount).clamp(0.0, 1.0) : 0.0;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 1.5),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 26,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$star',
                                        style: const TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.star_rounded,
                                        size: 11,
                                        color: Color(0xFFF59E0B),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: pct,
                                      minHeight: 6,
                                      backgroundColor: AppTheme.bgPrimary,
                                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SizedBox(
                                  width: 20,
                                  child: Text(
                                    count.toString(),
                                    textAlign: TextAlign.right,
                                    style: const TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 10,
                                      color: AppTheme.textTertiary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // ── Ratings & Reviews Section (Bottom of Page) ─────────────────────

  Widget _buildReviewsSection(BuildContext context) {
    return SliverToBoxAdapter(
      child: Consumer2<ReviewProvider, AuthProvider>(
        builder: (context, reviewProvider, authProvider, _) {
          final reviews = reviewProvider.reviewsForShop(_storeId);
          final avgRating = reviewProvider.averageRatingForShop(_storeId);
          final reviewCount = reviewProvider.reviewCountForShop(_storeId);
          final userId = authProvider.userId;
          final hasReviewed = userId != null && reviews.any((r) => r.userId == userId);

          // Live filter based on search query and star filter
          final filteredReviews = reviews.where((r) {
            if (_selectedStarFilter != null && r.rating.round() != _selectedStarFilter) {
              return false;
            }
            if (_reviewSearchQuery.trim().isNotEmpty) {
              final q = _reviewSearchQuery.trim().toLowerCase();
              final comment = (r.reviewText ?? '').toLowerCase();
              final author = (r.userName ?? '').toLowerCase();
              if (!comment.contains(q) && !author.contains(q)) {
                return false;
              }
            }
            return true;
          }).toList();

          return Container(
            color: AppTheme.white,
            margin: const EdgeInsets.only(top: AppTheme.md),
            padding: const EdgeInsets.all(AppTheme.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Customer Reviews',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        if (reviewCount > 0)
                          Row(
                            children: [
                              const Icon(LucideIcons.star, color: Color(0xFFF59E0B), size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${avgRating.toStringAsFixed(1)} / 5.0 ($reviewCount ${reviewCount == 1 ? "review" : "reviews"})',
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          )
                        else
                          const Text(
                            'No reviews yet',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 13,
                              color: AppTheme.textTertiary,
                            ),
                          ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: _showReviewModal,
                      icon: Icon(hasReviewed ? LucideIcons.check : LucideIcons.edit3, size: 14, color: AppTheme.textPrimary),
                      label: Text(
                        hasReviewed ? 'Update Review' : 'Write a Review',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        backgroundColor: AppTheme.bgPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: AppTheme.veryLightGray),
                        ),
                      ),
                    ),
                  ],
                ),
                if (reviews.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  // Search within reviews
                  Container(
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.bgPrimary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.veryLightGray),
                    ),
                    child: TextField(
                      controller: _reviewSearchController,
                      onChanged: (val) => setState(() => _reviewSearchQuery = val),
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 13,
                        color: AppTheme.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search reviews...',
                        hintStyle: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          color: AppTheme.textTertiary,
                        ),
                        prefixIcon: const Icon(LucideIcons.search, size: 16, color: AppTheme.textTertiary),
                        suffixIcon: _reviewSearchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(LucideIcons.x, size: 14, color: AppTheme.textTertiary),
                                onPressed: () {
                                  _reviewSearchController.clear();
                                  setState(() => _reviewSearchQuery = '');
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Rating filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildReviewFilterChip(
                          isSelected: _selectedStarFilter == null,
                          onTap: () => setState(() => _selectedStarFilter = null),
                          child: Text(
                            'All',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 12,
                              fontWeight: _selectedStarFilter == null ? FontWeight.w700 : FontWeight.w500,
                              color: _selectedStarFilter == null ? Colors.white : AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ...[5, 4, 3, 2, 1].map((star) {
                          final isSelected = _selectedStarFilter == star;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: _buildReviewFilterChip(
                              isSelected: isSelected,
                              onTap: () => setState(() {
                                _selectedStarFilter = _selectedStarFilter == star ? null : star;
                              }),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$star',
                                    style: TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 12,
                                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                      color: isSelected ? Colors.white : AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    Icons.star_rounded,
                                    size: 13,
                                    color: isSelected ? Colors.white : const Color(0xFFF59E0B),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (reviews.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.bgPrimary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.veryLightGray),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.messageSquare, color: AppTheme.textTertiary, size: 36),
                        const SizedBox(height: 8),
                        const Text(
                          'No reviews yet',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Be the first to share your experience with this store!',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton.icon(
                          onPressed: _showReviewModal,
                          icon: const Icon(LucideIcons.edit3, size: 14),
                          label: const Text(
                            'Write the First Review',
                            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.textPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (filteredReviews.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppTheme.bgPrimary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.veryLightGray),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.searchX, color: AppTheme.textTertiary, size: 32),
                        const SizedBox(height: 8),
                        const Text(
                          'No matching reviews',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Try adjusting your search terms or star rating filter.',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            _reviewSearchController.clear();
                            setState(() {
                              _reviewSearchQuery = '';
                              _selectedStarFilter = null;
                            });
                          },
                          child: const Text('Reset Filters'),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: filteredReviews.length,
                    separatorBuilder: (context, index) => const Divider(height: 24, color: AppTheme.veryLightGray),
                    itemBuilder: (context, index) {
                      final r = filteredReviews[index];
                      final author = r.userName?.trim().isNotEmpty == true ? r.userName!.trim() : 'Customer';
                      final initial = author.isNotEmpty ? author[0].toUpperCase() : 'C';
                      final dateStr = _formatReviewDate(r.timestamp);
                      final reviewRating = (r.rating > 0 ? r.rating : 5.0).round().clamp(1, 5);

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.bgPrimary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.veryLightGray),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: AppTheme.primaryBlue.withValues(alpha: 0.15),
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      fontFamily: 'Outfit',
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primaryBlue,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        author,
                                        style: const TextStyle(
                                          fontFamily: 'Outfit',
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      if (dateStr.isNotEmpty)
                                        Text(
                                          dateStr,
                                          style: const TextStyle(
                                            fontFamily: 'Outfit',
                                            fontSize: 11,
                                            color: AppTheme.textTertiary,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: List.generate(5, (i) {
                                    final isFilled = i < reviewRating;
                                    return Icon(
                                      isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                      color: isFilled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                                      size: 16,
                                    );
                                  }),
                                ),
                              ],
                            ),
                            if (r.reviewText?.isNotEmpty == true) ...[
                              const SizedBox(height: 10),
                              Text(
                                r.reviewText!,
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13,
                                  color: AppTheme.textPrimary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildReviewFilterChip({
    required Widget child,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.textPrimary : AppTheme.bgPrimary,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.textPrimary : AppTheme.veryLightGray,
            width: 1,
          ),
        ),
        child: child,
      ),
    );
  }

  String _formatReviewDate(DateTime? dt) {
    if (dt == null) return '';
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
  }

  void _showReviewModal() {
    final authProvider = context.read<AuthProvider>();
    final userId = authProvider.userId ?? 'guest_customer';
    final profileName = context.read<ProfileProvider>().userName;

    final existingReviews = context.read<ReviewProvider>().reviewsForShop(_storeId);
    final myReview = existingReviews.where((r) => r.userId == userId).firstOrNull;

    double rating = myReview?.rating ?? 5.0;
    final nameController = TextEditingController(
      text: myReview?.userName ?? (profileName.isNotEmpty ? profileName : ''),
    );
    final textController = TextEditingController(text: myReview?.reviewText ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final starLabels = {
              1.0: '1.0 - Poor',
              2.0: '2.0 - Fair',
              3.0: '3.0 - Average',
              4.0: '4.0 - Good',
              5.0: '5.0 - Excellent',
            };

            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.veryLightGray,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                myReview != null ? 'Edit Your Review' : 'Write a Review',
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 19,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _storeName,
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.x, size: 20),
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      // Rating selection
                      Center(
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(5, (index) {
                                final starVal = index + 1.0;
                                final isFilled = starVal <= rating;
                                return IconButton(
                                  onPressed: () => setModalState(() => rating = starVal),
                                  icon: Icon(
                                    isFilled ? Icons.star_rounded : Icons.star_outline_rounded,
                                    color: isFilled ? const Color(0xFFF59E0B) : const Color(0xFFCBD5E1),
                                    size: 34,
                                  ),
                                );
                              }),
                            ),
                            Text(
                              starLabels[rating] ?? '${rating.toStringAsFixed(1)} Stars',
                              style: const TextStyle(
                                fontFamily: 'Outfit',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFF59E0B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      // Name input
                      const Text(
                        'Your Name (Optional)',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: nameController,
                        decoration: InputDecoration(
                          hintText: 'e.g. John Doe',
                          hintStyle: const TextStyle(fontFamily: 'Outfit', color: AppTheme.textTertiary, fontSize: 13.5),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.veryLightGray)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.veryLightGray)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.textPrimary)),
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Feedback text input
                      const Text(
                        'Review Comments',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: textController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: 'Share your experience with this store and products...',
                          hintStyle: const TextStyle(fontFamily: 'Outfit', color: AppTheme.textTertiary, fontSize: 13.5),
                          contentPadding: const EdgeInsets.all(14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.veryLightGray)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.veryLightGray)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.textPrimary)),
                        ),
                      ),
                      const SizedBox(height: 20),
                      // Submit button
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: Consumer<ReviewProvider>(
                          builder: (context, reviewProvider, _) {
                            final isSubmitting = reviewProvider.isSubmitting;
                            return ElevatedButton(
                              onPressed: isSubmitting
                                  ? null
                                  : () async {
                                      final authorName = nameController.text.trim().isNotEmpty
                                          ? nameController.text.trim()
                                          : (profileName.isNotEmpty ? profileName : 'Customer');
                                      final review = ShopReview(
                                        userId: userId,
                                        shopId: _storeId,
                                        rating: rating,
                                        reviewText: textController.text.trim().isEmpty ? null : textController.text.trim(),
                                        userName: authorName,
                                        timestamp: DateTime.now(),
                                      );
                                      final success = await reviewProvider.submitReview(review);
                                      if (success && context.mounted) {
                                        Navigator.pop(context);
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Review submitted successfully! Thank you for your feedback.'),
                                            behavior: SnackBarBehavior.floating,
                                            backgroundColor: Color(0xFF2E7D32),
                                          ),
                                        );
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.textPrimary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                              child: isSubmitting
                                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                  : Text(
                                      myReview != null ? 'Update Review' : 'Submit Review',
                                      style: const TextStyle(fontFamily: 'Outfit', fontSize: 15, fontWeight: FontWeight.w700),
                                    ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Search bar used inside the bottom sheet.
  Widget _buildSheetSearchBar(BuildContext context, VoidCallback onTap,
      {ProductSheetState sheetState = ProductSheetState.half}) {
    return ProductSheetSearchBar(
      controller: _searchController,
      sheetState: sheetState,
      onTap: onTap,
      shopName: _storeName,
      hintText: 'Search in $_storeName...',
      onChanged: (val) {
        setState(() => _searchQuery = val.toLowerCase());
      },
    );
  }

  Widget _buildSliverAppBar(BuildContext context) {
    return SliverAppBar(
      expandedHeight: 290,
      pinned: true,
      backgroundColor: AppTheme.primaryBlue,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(AppTheme.sm),
        child: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.darkGray.withOpacity(0.4),
              shape: BoxShape.circle,
            ),
            child: const Icon(LucideIcons.arrowLeft, color: AppTheme.white, size: 20),
          ),
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Consumer<FavoritesProvider>(
            builder: (context, favoritesProvider, _) {
              final isFavorited = favoritesProvider.isFavorited(_storeId);
              return GestureDetector(
                onTap: () {
                  favoritesProvider.toggleFavorite(FavoriteItem(
                    id: _storeId,
                    name: _storeName,
                    type: 'store',
                    image: _storeImage,
                    rating: double.tryParse(_storeRating) ?? 4.5,
                  ));
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppTheme.darkGray.withOpacity(0.4),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isFavorited ? Icons.favorite_rounded : LucideIcons.heart,
                    color: isFavorited ? AppTheme.errorRed : AppTheme.white,
                    size: 18,
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: AppTheme.md, left: 4),
          child: GestureDetector(
            onTap: () {},
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppTheme.darkGray.withOpacity(0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(LucideIcons.share2, color: AppTheme.white, size: 18),
            ),
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            widget.store['id'] != null || widget.heroTag != null
                ? Hero(
                    tag: widget.heroTag ?? 'store-${widget.store["id"]}',
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 1500),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: Image.network(
                        _storeImages[_currentImageIndex],
                        key: ValueKey<int>(_currentImageIndex),
                        width: double.infinity,
                        height: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(key: ValueKey('error'), color: AppTheme.primaryBlue),
                      ),
                    ),
                  )
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 1500),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: Image.network(
                      _storeImages[_currentImageIndex],
                      key: ValueKey<int>(_currentImageIndex),
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(key: ValueKey('error'), color: AppTheme.primaryBlue),
                    ),
                  ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppTheme.darkGray.withOpacity(0.35),
                    Colors.transparent,
                    AppTheme.darkGray.withOpacity(0.85),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
            Positioned(
              bottom: AppTheme.xl,
              left: AppTheme.xl,
              right: AppTheme.xl,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          _storeName,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            color: AppTheme.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (_isVerified) ...[
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, size: 20, color: AppTheme.primary),
                      ],
                      const SizedBox(width: 10),
                      GestureDetector(
                        onTap: () => setState(() => _isFollowing = !_isFollowing),
                        child: AnimatedContainer(
                          duration: AppDurations.normal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppTheme.md,
                            vertical: AppTheme.xs,
                          ),
                          decoration: BoxDecoration(
                            color: _isFollowing ? AppTheme.white : AppTheme.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                            border: Border.all(
                              color: _isFollowing ? AppTheme.white : AppTheme.white.withOpacity(0.4),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isFollowing ? LucideIcons.check : LucideIcons.plus,
                                size: 13,
                                color: _isFollowing ? AppTheme.primaryBlue : AppTheme.white,
                              ),
                              const SizedBox(width: 4),
                              AnimatedSwitcher(
                                duration: AppDurations.fast,
                                child: Text(
                                  _isFollowing ? 'Unfollow' : 'Follow',
                                  key: ValueKey(_isFollowing),
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: _isFollowing ? AppTheme.primaryBlue : AppTheme.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  if (widget.store['categories'] != null)
                    Text(
                      (widget.store['categories'] as List<String>).join(' • '),
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        color: AppTheme.white.withOpacity(0.75),
                        fontSize: 13,
                      ),
                    ),
                  const SizedBox(height: AppTheme.md),
                  Row(
                    children: [
                      _buildInfoPill(LucideIcons.star, _storeRating, const Color(0xFFF59E0B)),
                      const SizedBox(width: AppTheme.sm),
                      _buildInfoPill(LucideIcons.clock, _storeTime, AppTheme.white),
                      const SizedBox(width: AppTheme.sm),
                      _buildInfoPill(LucideIcons.truck, 'Free Delivery', AppTheme.paleCyan),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.sm,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: _isVacationMode ? AppTheme.errorRed : AppTheme.successGreen,
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Text(
                          _isVacationMode ? 'CLOSED' : 'OPEN',
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            color: AppTheme.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (_isVacationMode) ...[
                    const SizedBox(height: AppTheme.md),
                    _buildVacationBanner(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVacationBanner() {
    final msg = _vacationMessage?.isNotEmpty == true
        ? _vacationMessage!
        : 'We are temporarily taking a break. We will resume taking orders shortly.';
    final date = _expectedResumeDate;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(LucideIcons.palmtree, color: Color(0xFFD97706), size: 16),
              SizedBox(width: 6),
              Text(
                'Store on Vacation • Orders Paused',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  color: Color(0xFF92400E),
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            msg,
            style: const TextStyle(
              fontFamily: 'Outfit',
              color: Color(0xFF78350F),
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (date != null && date.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(LucideIcons.calendar, size: 12, color: Color(0xFFD97706)),
                const SizedBox(width: 4),
                Text(
                  'Expected to resume: ${date.trim()}',
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    color: Color(0xFF92400E),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  void _checkAndShowPopups(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'store_visited_${_storeId}';
    final hasVisited = prefs.getBool(key) ?? false;

    if (!mounted) return;

    if (!hasVisited) {
      // First visit — show the dialog popup, then mark as visited
      await prefs.setBool(key, true);
      if (!mounted) return;
      setState(() => _hasSeenPopup = false);
      _showOffersDialog(context, _getAnnouncements());
    } else {
      // Returning visit — use inline offers banner instead of popup
      setState(() => _hasSeenPopup = true);
    }
  }

  List<Map<String, dynamic>> _getAnnouncements() {
    final rawAnnouncements = widget.store['announcements'] as List<dynamic>? ?? [];
    return rawAnnouncements.isNotEmpty
        ? rawAnnouncements.cast<Map<String, dynamic>>()
        : [
            {
              'title': 'Weekend Flash Sale',
              'description': 'Get 20% off on all bakery products above ₹299.',
              'discount': '20% OFF',
              'icon': '🔥',
              'gradient': [const Color(0xFFFF6B35), const Color(0xFFFF4500)],
            },
            {
              'title': 'Free Delivery',
              'description': 'Free delivery on your first order from this store.',
              'discount': 'FREE',
              'icon': '🚚',
              'gradient': [const Color(0xFF6366F1), const Color(0xFF8B5CF6)],
            },
            {
              'title': 'Buy 1 Get 1',
              'description': 'Selected snacks are now Buy 1 Get 1 for today.',
              'discount': 'BOGO',
              'icon': '🎁',
              'gradient': [const Color(0xFF059669), const Color(0xFF0D9488)],
            },
          ];
  }

  void _showOffersDialog(BuildContext context, List<dynamic> announcements) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (BuildContext context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: AppTheme.md,
              vertical: AppTheme.xxl,
            ),
            child: FadeInUp(
              duration: const Duration(milliseconds: 400),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 430),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.white.withOpacity(0.18),
                      AppTheme.white.withOpacity(0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(
                    color: AppTheme.white.withOpacity(0.28),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.28),
                      blurRadius: 32,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppTheme.xl),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFFF59E0B).withOpacity(0.22),
                            const Color(0xFFEC4899).withOpacity(0.16),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(AppTheme.radiusXl),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppTheme.white.withOpacity(0.16),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppTheme.white.withOpacity(0.24),
                                width: 1.2,
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.sparkles,
                              color: AppTheme.white,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppTheme.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Special Offers! 🎉',
                                  style: const TextStyle(
                                    fontFamily: 'Outfit',
                                    color: AppTheme.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '${announcements.length} new announcement${announcements.length > 1 ? 's' : ''}',
                                  style: TextStyle(
                                    fontFamily: 'Outfit',
                                    color: AppTheme.white.withOpacity(0.76),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(AppTheme.xs),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.08),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.18),
                                ),
                              ),
                              child: const Icon(
                                LucideIcons.x,
                                color: AppTheme.white,
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      constraints: const BoxConstraints(
                        maxHeight: 300,
                      ),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppTheme.xl,
                          AppTheme.lg,
                          AppTheme.xl,
                          AppTheme.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ...announcements.asMap().entries.map((entry) {
                              final index = entry.key;
                              final announcement = entry.value as Map<String, dynamic>?;
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: index < announcements.length - 1 ? AppTheme.md : 0,
                                ),
                                child: _buildOfferCard(announcement),
                              );
                            }).toList(),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppTheme.xl,
                        AppTheme.md,
                        AppTheme.xl,
                        AppTheme.xl,
                      ),
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          _showWelcomeDialog(context);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: AppTheme.md,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppTheme.white.withOpacity(0.24),
                                AppTheme.white.withOpacity(0.12),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                            border: Border.all(
                              color: AppTheme.white.withOpacity(0.18),
                            ),
                          ),
                          child: const Text(
                            'Explore Now',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              color: AppTheme.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOfferCard(Map<String, dynamic>? offer) {
    if (offer == null) return const SizedBox();
    
    final title = offer['title'] as String? ?? 'Special Offer';
    final description = offer['description'] as String? ?? '';
    final discount = offer['discount'] as String? ?? '';
    
    return Container(
      padding: const EdgeInsets.all(AppTheme.md),
      decoration: BoxDecoration(
        color: AppTheme.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: AppTheme.white.withOpacity(0.12),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    color: AppTheme.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (discount.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.24),
                    borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    border: Border.all(
                      color: const Color(0xFFF59E0B).withOpacity(0.35),
                    ),
                  ),
                  child: Text(
                    discount,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      color: AppTheme.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: AppTheme.sm),
            Text(
              description,
              style: TextStyle(
                fontFamily: 'Outfit',
                color: AppTheme.white.withOpacity(0.78),
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.45,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showWelcomeDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (BuildContext context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: AppTheme.md,
              vertical: AppTheme.xxl,
            ),
            child: FadeInUp(
              duration: const Duration(milliseconds: 400),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 430),
                padding: const EdgeInsets.all(AppTheme.xl),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.white.withOpacity(0.18),
                      AppTheme.white.withOpacity(0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(
                    color: AppTheme.white.withOpacity(0.28),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.28),
                      blurRadius: 32,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: AppTheme.white.withOpacity(0.16),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppTheme.white.withOpacity(0.24),
                              width: 1.2,
                            ),
                          ),
                          child: const Icon(
                            LucideIcons.store,
                            color: AppTheme.white,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: AppTheme.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome! 👋',
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  color: AppTheme.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                _storeName,
                                style: const TextStyle(
                                  fontFamily: 'Outfit',
                                  color: AppTheme.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(AppTheme.xs),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.08),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white.withOpacity(0.18),
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.x,
                              color: AppTheme.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.lg),
                    Container(
                      padding: const EdgeInsets.all(AppTheme.md),
                        decoration: BoxDecoration(
                          color: AppTheme.white.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          border: Border.all(
                            color: AppTheme.white.withOpacity(0.12),
                          ),
                        ),
                      child: Text(
                        'Explore our exclusive deals and discover fresh items curated just for you. Enjoy fast delivery and premium quality with every order!',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: AppTheme.white.withOpacity(0.9),
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppTheme.lg),
                    Row(
                      children: [
                        Expanded(
                          child: _buildGlassStat('⭐', _storeRating, 'Rating'),
                        ),
                        const SizedBox(width: AppTheme.sm),
                        Expanded(
                          child: _buildGlassStat('🚚', _storeTime, 'Delivery'),
                        ),
                        const SizedBox(width: AppTheme.sm),
                        Expanded(
                          child: _buildGlassStat('🎁', 'Free', 'Shipping'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTheme.lg),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppTheme.md,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.white.withOpacity(0.24),
                              AppTheme.white.withOpacity(0.12),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          border: Border.all(
                            color: AppTheme.white.withOpacity(0.18),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.white.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Text(
                          'Start Shopping',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            color: AppTheme.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGlassStat(String emoji, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.sm),
      decoration: BoxDecoration(
        color: AppTheme.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: AppTheme.white.withOpacity(0.12),
        ),
      ),
      child: Column(
        children: [
          Text(
            emoji,
            style: const TextStyle(fontSize: 14),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Outfit',
              color: AppTheme.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Outfit',
              color: AppTheme.white.withOpacity(0.68),
              fontSize: 8,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoPill(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 14),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontFamily: 'Outfit',
            color: AppTheme.white.withOpacity(0.9),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: AppTheme.lg),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        border: Border.all(color: AppTheme.veryLightGray),
        boxShadow: AppTheme.shadowSmall,
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
        decoration: const InputDecoration(
          icon: Icon(LucideIcons.search, color: AppTheme.textTertiary, size: 18),
          hintText: 'Search inside store...',
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = _selectedCategory == index;
          final cat = _categories[index];
          final item = CategoryCatalog.find(cat);
          return CategoryPillItem(
            item: item,
            isSelected: isSelected,
            onTap: () => setState(() => _selectedCategory = index),
          );
        },
      ),
    );
  }



  Widget _buildProductSection(
    BuildContext context,
    String title,
    List<Map<String, dynamic>> products,
  ) {
    final filteredProducts = _searchQuery.isEmpty
        ? products
        : products.where((p) => (p['name'] as String).toLowerCase().contains(_searchQuery)).toList();

    if (filteredProducts.isEmpty) return const SizedBox();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            GestureDetector(
              onTap: () {
                setState(() {
                  if (_expandedCategoryTitle == title) {
                    _expandedCategoryTitle = null;
                  } else {
                    _expandedCategoryTitle = title;
                  }
                });
              },
              child: Text(
                _expandedCategoryTitle == title ? 'Show less' : 'View all',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.primaryBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.lg),
        if (_expandedCategoryTitle == title)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: AppTheme.md,
              mainAxisSpacing: AppTheme.md,
            ),
            itemCount: filteredProducts.length,
            itemBuilder: (context, index) {
              return FadeInUp(
                delay: Duration(milliseconds: 50 * index),
                child: _buildProductCard(context, filteredProducts[index]),
              );
            },
          )
        else
          SizedBox(
            height: 250,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: filteredProducts.length,
              itemBuilder: (context, index) {
                return FadeInRight(
                  delay: Duration(milliseconds: 80 * index),
                  child: _buildProductCard(context, filteredProducts[index]),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildProductCard(BuildContext context, Map<String, dynamic> product) {
    final isSoldOut = product['isSoldOut'] == true;
    final price = (product['price'] as num).toDouble();

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(
              product: product,
              storeName: _storeName,
              storeId: _storeId,
            ),
          ),
        );
      },
      child: Container(
        width: 165,
        margin: const EdgeInsets.only(right: AppTheme.md),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          border: Border.all(color: AppTheme.veryLightGray),
          boxShadow: AppTheme.shadowSmall,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppTheme.radiusXl),
              ),
              child: Stack(
                children: [
                  Image.network(
                    product['image'] as String,
                    height: 130,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    color: isSoldOut ? Colors.grey : null,
                    colorBlendMode: isSoldOut ? BlendMode.saturation : null,
                    errorBuilder: (_, __, ___) => Container(
                      height: 130,
                      color: AppTheme.bgSecondary,
                    ),
                  ),
                  Positioned(
                    top: AppTheme.sm,
                    right: AppTheme.sm,
                    child: Consumer<FavoritesProvider>(
                      builder: (context, favoritesProvider, _) {
                        final productId = '${_storeId}_${product["name"]}';
                        final isFavorited = favoritesProvider.isFavorited(productId);
                        return GestureDetector(
                          onTap: () {
                            favoritesProvider.toggleFavorite(FavoriteItem(
                              id: productId,
                              name: product['name'] as String,
                              type: 'product',
                              image: product['image'] as String?,
                              rating: 4.5,
                            ));
                          },
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: AppTheme.white,
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.shadowSmall,
                            ),
                            child: Icon(
                              isFavorited ? Icons.favorite_rounded : LucideIcons.heart,
                              color: isFavorited ? AppTheme.errorRed : AppTheme.textTertiary,
                              size: 14,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  if (product['tag'] != null)
                    Positioned(
                      top: AppTheme.sm,
                      left: AppTheme.sm,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.sm,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: product['tag'] == 'BEST'
                              ? const Color(0xFFF59E0B)
                              : AppTheme.errorRed,
                          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: Text(
                          product['tag'] as String,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            color: AppTheme.white,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  if (isSoldOut)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withOpacity(0.3),
                        child: const Center(
                          child: Text(
                            'SOLD OUT',
                            style: TextStyle(
                              fontFamily: 'Outfit',
                              color: AppTheme.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTheme.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'] as String,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product['weight'] as String,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppTheme.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '₹${price.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppTheme.primaryBlue,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      GestureDetector(
                        onTap: isSoldOut
                            ? null
                            : () => _addToCart(context, product, price),
                        child: AnimatedContainer(
                          duration: AppDurations.fast,
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: isSoldOut
                                ? AppTheme.veryLightGray
                                : AppTheme.primaryBlue,
                            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                          ),
                          child: Icon(
                            LucideIcons.plus,
                            color: isSoldOut ? AppTheme.textTertiary : AppTheme.white,
                            size: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _addToCart(
    BuildContext context,
    Map<String, dynamic> product,
    double price,
  ) {
    if (_isVacationMode) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Store is currently on vacation mode and not accepting orders.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final cart = context.read<CartProvider>();
    final productObj = Product(
      id: '${_storeId}_${product["name"]}',
      name: product['name'] as String,
      category: product['category'] as String? ?? 'General',
      price: price,
      image: product['image'] as String?,
    );
    cart.addToCart(productObj, _storeName);

    // Show cart bar
    setState(() {
      _showCartBar = true;
    });

    // Hide cart bar after 2 seconds
    _cartBarTimer?.cancel();
    _cartBarTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showCartBar = false;
        });
      }
    });
  }

  // ═══════════════════════════════════════════════════════════════════
  // INLINE OFFERS SECTION (shown on returning visits instead of popup)
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildInlineOffersSection(BuildContext context) {
    final offers = _getAnnouncements();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF59E0B), Color(0xFFEC4899)],
                    ),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '🎉 OFFERS',
                    style: TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 1,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Offers for You',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ],
            ),
            GestureDetector(
              onTap: () => _showOffersDialog(context, offers),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.md,
                  vertical: AppTheme.xs,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(
                    color: AppTheme.primaryBlue.withValues(alpha: 0.2),
                  ),
                ),
                child: const Text(
                  'See all',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Exclusive deals active right now',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppTheme.lg),

        // Horizontal scroll of offer cards
        SizedBox(
          height: 142,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: offers.length,
            itemBuilder: (context, index) {
              final offer = offers[index];
              final gradientColors = offer['gradient'] as List<Color>? ??
                  [AppTheme.primaryBlue, AppTheme.softRoyalBlue];
              final icon = offer['icon'] as String? ?? '🎉';
              final title = offer['title'] as String? ?? 'Special Offer';
              final description = offer['description'] as String? ?? '';
              final discount = offer['discount'] as String? ?? '';

              return FadeInRight(
                delay: Duration(milliseconds: 60 * index),
                child: GestureDetector(
                  onTap: () => _showOffersDialog(context, [offer]),
                  child: Container(
                    width: 220,
                    margin: const EdgeInsets.only(right: AppTheme.md),
                    padding: const EdgeInsets.all(AppTheme.lg),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradientColors,
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      boxShadow: [
                        BoxShadow(
                          color: gradientColors[0].withValues(alpha: 0.32),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // Icon bubble
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  icon,
                                  style: const TextStyle(fontSize: 18),
                                ),
                              ),
                            ),
                            const Spacer(),
                            // Discount badge
                            if (discount.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Text(
                                  discount,
                                  style: const TextStyle(
                                    fontFamily: 'Outfit',
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Title
                        Text(
                          title,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        // Description
                        Text(
                          description,
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: Colors.white.withValues(alpha: 0.82),
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: AppTheme.lg),
        const Divider(color: Color(0xFFF0F3F7)),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════
  // TRENDING SECTION (embedded in shop)
  // ═══════════════════════════════════════════════════════════════════

  Widget _buildShopTrendingSection(BuildContext context) {
    final trending = [
      {
        'name': 'Alphonso Mangoes',
        'price': 249.0,
        'originalPrice': '₹320',
        'image': 'https://images.unsplash.com/photo-1601493700631-2b16ec4b4716?auto=format&fit=crop&w=400&q=80',
        'tag': '🔥 Hot',
        'rank': 1,
        'orders': '2.4k orders',
        'tagColor': const Color(0xFFFF4500),
        'category': 'Fresh Fruits',
        'weight': 'Approx. 1kg',
        'description': 'Premium Alphonso mangoes sourced fresh — one of the most trending items across all stores in Coimbatore this season.',
        'requiresPreOrder': false,
        'noticeHours': 0,
      },
      {
        'name': 'Sourdough Bread',
        'price': 179.0,
        'originalPrice': '₹220',
        'image': 'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=400&q=80',
        'tag': '⚡ Fast',
        'rank': 2,
        'orders': '1.8k orders',
        'tagColor': const Color(0xFF7C3AED),
        'category': 'Bakery',
        'weight': '500g loaf',
        'description': 'Freshly baked sourdough — a fast-moving crowd favourite trending at the top of our weekly charts.',
        'requiresPreOrder': false,
        'noticeHours': 0,
      },
      {
        'name': 'Greek Yoghurt',
        'price': 89.0,
        'originalPrice': '₹110',
        'image': 'https://images.unsplash.com/photo-1488477181946-6428a0291777?auto=format&fit=crop&w=400&q=80',
        'tag': '🌿 Organic',
        'rank': 3,
        'orders': '1.1k orders',
        'tagColor': const Color(0xFF059669),
        'category': 'Dairy & Eggs',
        'weight': '400g',
        'description': 'Rich, creamy organic Greek yoghurt — high protein and incredibly popular with health-conscious shoppers.',
        'requiresPreOrder': false,
        'noticeHours': 0,
      },
      {
        'name': 'Cold Brew Coffee',
        'price': 199.0,
        'originalPrice': '₹249',
        'image': 'https://images.unsplash.com/photo-1461023058943-07fcbe16d735?auto=format&fit=crop&w=400&q=80',
        'tag': '☕ Popular',
        'rank': 4,
        'orders': '760 orders',
        'tagColor': const Color(0xFF92400E),
        'category': 'Beverages',
        'weight': '300ml',
        'description': 'Smooth cold brew coffee steeped for 18 hours. A top seller every single day.',
        'requiresPreOrder': false,
        'noticeHours': 0,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFF6B35), Color(0xFFFF4500)],
                ),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                '🔥 LIVE',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                  letterSpacing: 1,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Trending in Store',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'What customers are buying right now',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppTheme.lg),
        SizedBox(
          height: 218,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: trending.length,
            itemBuilder: (context, index) {
              return FadeInRight(
                delay: Duration(milliseconds: 60 * index),
                child: _buildShopTrendingCard(context, trending[index], index),
              );
            },
          ),
        ),
        const SizedBox(height: AppTheme.lg),
        const Divider(color: Color(0xFFF0F3F7)),
      ],
    );
  }

  Widget _buildShopTrendingCard(
    BuildContext context,
    Map<String, dynamic> item,
    int index,
  ) {
    final rankColors = [
      [const Color(0xFFFFD700), const Color(0xFFFF8C00)],
      [const Color(0xFFC0C0C0), const Color(0xFF808080)],
      [const Color(0xFFCD7F32), const Color(0xFF8B4513)],
      [AppTheme.primaryBlue, AppTheme.softRoyalBlue],
    ];
    final colors = rankColors[index < 4 ? index : 3];
    final price = item['price'] as double;
    final originalPrice = item['originalPrice'] as String;
    final isSoldOut = item['isSoldOut'] == true;

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailPage(
              product: item,
              storeName: _storeName,
              storeId: _storeId,
            ),
          ),
        );
      },
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: AppTheme.md),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          boxShadow: AppTheme.shadowMedium,
          border: Border.all(color: AppTheme.veryLightGray),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppTheme.radiusXl),
                  ),
                  child: SizedBox(
                    height: 110,
                    width: double.infinity,
                    child: Image.network(
                      item['image'] as String,
                      fit: BoxFit.cover,
                      color: isSoldOut ? Colors.grey : null,
                      colorBlendMode: isSoldOut ? BlendMode.saturation : null,
                      errorBuilder: (_, __, ___) => Container(
                        color: AppTheme.bgSecondary,
                        child: const Icon(
                          Icons.image_outlined,
                          color: AppTheme.textTertiary,
                        ),
                      ),
                    ),
                  ),
                ),
                // Rank badge
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: colors,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: colors[0].withValues(alpha: 0.4),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        '#${item["rank"]}',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
                // Tag
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: (item['tagColor'] as Color).withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      item['tag'] as String,
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 8,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['name'] as String,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['category'] as String,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textTertiary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '₹${price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        originalPrice,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textTertiary,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['orders'] as String,
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFFFF4500),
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

  void _sendRegularsOffer(BuildContext context) {
    final messageController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: true,
      barrierColor: Colors.black.withOpacity(0.6),
      builder: (BuildContext context) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: AppTheme.md,
              vertical: AppTheme.xxl,
            ),
            child: FadeInUp(
              duration: const Duration(milliseconds: 400),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 430),
                padding: const EdgeInsets.all(AppTheme.xl),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppTheme.white.withOpacity(0.18),
                      AppTheme.white.withOpacity(0.08),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  border: Border.all(
                    color: AppTheme.white.withOpacity(0.28),
                    width: 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.28),
                      blurRadius: 32,
                      offset: const Offset(0, 16),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: AppTheme.white.withOpacity(0.16),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.white.withOpacity(0.24),
                                  width: 1.2,
                                ),
                              ),
                              child: const Icon(
                                LucideIcons.send,
                                color: AppTheme.white,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: AppTheme.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Send Offer',
                                    style: const TextStyle(
                                      fontFamily: 'Outfit',
                                      color: AppTheme.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'To ${_regularCustomers.length} loyal customers',
                                    style: const TextStyle(
                                      fontFamily: 'Outfit',
                                      color: AppTheme.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: Container(
                                padding: const EdgeInsets.all(AppTheme.xs),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.08),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.16),
                                    width: 1,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.x,
                                  color: AppTheme.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppTheme.xl),
                        TextField(
                          controller: messageController,
                          maxLines: 4,
                          style: const TextStyle(
                            fontFamily: 'Outfit',
                            color: AppTheme.white,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter your offer or announcement...',
                            hintStyle: TextStyle(
                              color: AppTheme.white.withOpacity(0.5),
                              fontFamily: 'Outfit',
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              borderSide: BorderSide(
                                color: AppTheme.white.withOpacity(0.2),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              borderSide: BorderSide(
                                color: AppTheme.white.withOpacity(0.2),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                              borderSide: BorderSide(
                                color: AppTheme.primaryBlue.withOpacity(0.5),
                                width: 1.5,
                              ),
                            ),
                            filled: true,
                            fillColor: AppTheme.white.withOpacity(0.06),
                            contentPadding: const EdgeInsets.all(AppTheme.md),
                          ),
                        ),
                        const SizedBox(height: AppTheme.xl),
                        Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: AppTheme.md),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: AppTheme.white.withOpacity(0.2),
                                    ),
                                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        color: AppTheme.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTheme.md),
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  if (messageController.text.trim().isNotEmpty) {
                                    Navigator.pop(context);
                                    SnackbarUtil.showSuccess(
                                      context,
                                      'Offer sent to ${_regularCustomers.length} customers! 🎉',
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text('Please enter an offer message'),
                                        backgroundColor: Colors.red,
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: AppTheme.md),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [AppTheme.primaryBlue, AppTheme.softRoyalBlue],
                                    ),
                                    borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                                  ),
                                  child: const Center(
                                    child: Text(
                                      'Send',
                                      style: TextStyle(
                                        fontFamily: 'Outfit',
                                        color: AppTheme.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFloatingCartBar(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, _) {
        if (cart.isEmpty || !_showCartBar) return const SizedBox();
        return SafeArea(
          child: GestureDetector(
            onTap: () {
              Navigator.pushNamed(context, '/cart');
            },
            child: Container(
              margin: const EdgeInsets.all(AppTheme.lg),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.xl,
                vertical: AppTheme.md,
              ),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryBlue, AppTheme.softRoyalBlue],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryBlue.withOpacity(0.35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                    ),
                    child: Center(
                      child: Text(
                        cart.itemCount.toString(),
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          color: AppTheme.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.md),
                  Expanded(
                    child: Text(
                      'View cart',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        color: AppTheme.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '₹${cart.subtotal.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      color: AppTheme.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: AppTheme.sm),
                  const Icon(LucideIcons.arrowRight, color: AppTheme.white, size: 18),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
