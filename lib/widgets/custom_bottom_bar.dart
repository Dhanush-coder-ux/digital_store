import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../l10n/app_translations.dart';
import '../models/api_cart_provider.dart';

class CustomBottomBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const CustomBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const _tabs = [
    (LucideIcons.home, 'home'),
    (LucideIcons.layoutGrid, 'categories'),
    (LucideIcons.store, 'stores'),
    (LucideIcons.shoppingBag, 'cart'),
    (LucideIcons.user, 'profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final count = context.select<ApiCartProvider, int>(
      (cart) => cart.itemCount,
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.border)),
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        animationDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
        onDestinationSelected: (index) {
          if (index == currentIndex) return;
          HapticFeedback.selectionClick();
          onTap(index);
        },
        destinations: [
          for (final (index, (icon, key)) in _tabs.indexed)
            NavigationDestination(
              icon: Badge.count(
                count: count,
                isLabelVisible: key == 'cart' && count > 0,
                maxCount: 99,
                backgroundColor: AppTheme.primaryDark,
                child: _AnimatedTabIcon(
                  icon: icon,
                  selected: currentIndex == index,
                ),
              ),
              label: context.tr(key),
            ),
        ],
      ),
    );
  }
}

class _AnimatedTabIcon extends StatelessWidget {
  const _AnimatedTabIcon({required this.icon, required this.selected});

  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final child = Icon(icon, size: 22);
    if (!selected || MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 420),
      tween: Tween(begin: 0, end: 1),
      child: child,
      builder: (_, progress, child) {
        final bounce = Curves.easeOutBack.transform(progress);
        return Transform.translate(
          offset: Offset(0, 5 * (1 - bounce)),
          child: Transform.rotate(
            angle: (icon == LucideIcons.layoutGrid ? .65 : -.25) * (1 - bounce),
            child: Transform.scale(scale: .78 + .32 * bounce, child: child),
          ),
        );
      },
    );
  }
}
