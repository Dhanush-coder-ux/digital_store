// lib/core/widgets/empty_state.dart
//
// Reusable empty state widget for when lists have no data.
// Provides predefined states for common scenarios.
//

import 'package:flutter/material.dart';
import 'empty_illustration.dart';
export 'empty_illustration.dart';
import '../../theme/app_theme.dart';

class EmptyStateWidget extends StatelessWidget {
  final EmptyArt art;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyStateWidget({
    super.key,
    required this.art,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  factory EmptyStateWidget.noShops({VoidCallback? onRetry}) => EmptyStateWidget(
    art: EmptyArt.store,
    title: 'No Shops Available',
    subtitle: 'There are no shops near you right now.\nCheck back later!',
    actionLabel: 'Refresh',
    onAction: onRetry,
  );

  factory EmptyStateWidget.noProducts() => const EmptyStateWidget(
    art: EmptyArt.parcel,
    title: 'No Products Yet',
    subtitle: 'This shop hasn\'t added any products yet.',
  );

  factory EmptyStateWidget.noOrders() => const EmptyStateWidget(
    art: EmptyArt.parcel,
    title: 'No Orders Yet',
    subtitle: 'Your order history will appear here\nafter your first purchase.',
  );

  factory EmptyStateWidget.noFavorites() => const EmptyStateWidget(
    art: EmptyArt.heart,
    title: 'No Favorites Yet',
    subtitle: 'Products and shops you love\nwill appear here.',
  );

  factory EmptyStateWidget.noReviews() => const EmptyStateWidget(
    art: EmptyArt.review,
    title: 'No Reviews Yet',
    subtitle: 'Be the first to review this shop!',
  );

  factory EmptyStateWidget.noSearchResults() => const EmptyStateWidget(
    art: EmptyArt.search,
    title: 'No Results Found',
    subtitle: 'Try a different search term.',
  );

  factory EmptyStateWidget.noAddresses({VoidCallback? onAdd}) =>
      EmptyStateWidget(
        art: EmptyArt.pin,
        title: 'No Saved Addresses',
        subtitle: 'Add a delivery address to get started.',
        actionLabel: 'Add Address',
        onAction: onAdd,
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.xl,
          vertical: AppTheme.lg,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyIllustration(art),
              const SizedBox(height: AppTheme.md),
              Text(
                title,
                style: text.headlineSmall,
                textAlign: TextAlign.center,
              ),
              if (subtitle != null) ...[
                const SizedBox(height: AppTheme.sm),
                Text(
                  subtitle!,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(height: 1.45),
                ),
              ],
              if (onAction != null && actionLabel != null) ...[
                const SizedBox(height: AppTheme.xl),
                FilledButton(onPressed: onAction, child: Text(actionLabel!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
