import 'package:flutter/material.dart';

/// Mount each tab on first use and retain its scroll and form state.
class ShopTabStack extends StatefulWidget {
  const ShopTabStack({super.key, required this.index, required this.screens});

  final int index;
  final List<Widget> screens;

  @override
  State<ShopTabStack> createState() => _ShopTabStackState();
}

class _ShopTabStackState extends State<ShopTabStack>
    with SingleTickerProviderStateMixin {
  late final _visited = <int>{widget.index};
  late final _entrance = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 180),
  );

  @override
  void didUpdateWidget(ShopTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    _visited.add(widget.index);
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else {
      _entrance.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _entrance.drive(Tween(begin: .68, end: 1.0)),
      child: IndexedStack(
        index: widget.index,
        children: [
          for (var index = 0; index < widget.screens.length; index++)
            if (_visited.contains(index))
              TickerMode(
                enabled: index == widget.index,
                child: RepaintBoundary(child: widget.screens[index]),
              )
            else
              const SizedBox.shrink(),
        ],
      ),
    );
  }
}
