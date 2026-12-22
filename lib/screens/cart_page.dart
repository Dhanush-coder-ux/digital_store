import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:animate_do/animate_do.dart';
import '../models/api_cart_provider.dart';
import '../models/shop_provider.dart';
import '../models/shop_model.dart';
import '../models/return_policy_helper.dart';
import '../l10n/app_translations.dart';
import '../theme/app_theme.dart';
import 'api_checkout_page.dart';
import 'main_screen.dart';

class CartPage extends StatelessWidget {
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer2<ApiCartProvider, ShopProvider>(
      builder: (context, cart, shopProvider, child) {
        if (cart.isLoading && cart.items.isEmpty && cart.localItems.isEmpty) {
          return const Scaffold(
            backgroundColor: AppTheme.bgPrimary,
            body: Center(
              child: CircularProgressIndicator(color: AppTheme.primaryBlue),
            ),
          );
        }

        if (cart.isEmpty) {
          return Scaffold(
            backgroundColor: AppTheme.bgPrimary,
            appBar: AppBar(
              backgroundColor: AppTheme.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              title: Text(
                context.tr('my_cart'),
                style: const TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              centerTitle: true,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(color: AppTheme.veryLightGray, height: 1),
              ),
            ),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FadeInDown(
                      duration: const Duration(milliseconds: 400),
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.primaryBlue.withValues(alpha: 0.08),
                        ),
                        child: const Icon(
                          LucideIcons.shoppingBag,
                          size: 48,
                          color: AppTheme.primaryBlue,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FadeIn(
                      duration: const Duration(milliseconds: 500),
                      child: Text(
                        context.tr('cart_empty'),
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FadeIn(
                      duration: const Duration(milliseconds: 600),
                      child: Text(
                        context.tr('cart_empty_desc'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    FadeInUp(
                      duration: const Duration(milliseconds: 700),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            MainScreen.pageIndexNotifier.value = 0;
                          },
                          icon: const Icon(LucideIcons.arrowLeft, size: 18),
                          label: Text(
                            context.tr('start_shopping'),
                            style: const TextStyle(
                              fontFamily: 'Outfit',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryBlue,
                            foregroundColor: AppTheme.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Builder(
                      builder: (ctx) {
                        final activeShopId = cart.shopId;
                        Shop? activeShop;
                        if (activeShopId != null && activeShopId.isNotEmpty) {
                          activeShop = shopProvider.shops.where((s) => s.id == activeShopId).firstOrNull;
                        }
                        activeShop ??= shopProvider.shops.isNotEmpty ? shopProvider.shops.first : null;
                        return ReturnRefundTrustCard(shop: activeShop);
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        final shopId = cart.shopId;
        Shop? shop;
        if (shopId != null && shopId.isNotEmpty) {
          shop = shopProvider.shops.where((s) => s.id == shopId).firstOrNull;
        }

        shop ??= Shop(
          id: shopId ?? '',
          name: 'Store',
          categories: const [],
        );

        return ApiCheckoutPage(
          shop: shop,
          isTab: true,
        );
      },
    );
  }
}

/// Reassuring Trust Badge for Return & Refund Policy
class ReturnRefundTrustCard extends StatelessWidget {
  final EdgeInsetsGeometry? margin;
  final Shop? shop;
  final dynamic policy;

  const ReturnRefundTrustCard({
    super.key,
    this.margin,
    this.shop,
    this.policy,
  });

  @override
  Widget build(BuildContext context) {
    final policyInfo = ReturnPolicyInfo.resolve(
      shop: shop,
      productPolicy: policy,
    );

    final isNonReturnable = !policyInfo.isReturnable;
    final iconColor = isNonReturnable
        ? const Color(0xFFE11D48)
        : (policyInfo.isExchangeOnly ? const Color(0xFFD97706) : AppTheme.primaryBlue);
    final iconBgColor = isNonReturnable
        ? const Color(0xFFFFE4E6)
        : (policyInfo.isExchangeOnly ? const Color(0xFFFEF3C7) : AppTheme.skyBlue);
    final cardIcon = isNonReturnable
        ? LucideIcons.shieldAlert
        : (policyInfo.isExchangeOnly ? LucideIcons.refreshCw : LucideIcons.shieldCheck);

    final displayTitle = policyInfo.title.toLowerCase().contains('return')
        ? policyInfo.title
        : 'Return Policy • ${policyInfo.title}';

    return Container(
      margin: margin,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: iconBgColor.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: iconColor.withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              cardIcon,
              size: 18,
              color: iconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayTitle,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  policyInfo.details,
                  style: const TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
