import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';

const _ink = AppTheme.primaryText;
const _orange = AppTheme.primary;
const _cream = AppTheme.background;

class ShopiqWelcome extends StatefulWidget {
  const ShopiqWelcome({
    super.key,
    required this.onSignIn,
    required this.footer,
  });

  final VoidCallback onSignIn;
  final Widget footer;

  @override
  State<ShopiqWelcome> createState() => _ShopiqWelcomeState();
}

class _ShopiqWelcomeState extends State<ShopiqWelcome>
    with TickerProviderStateMixin {
  final _scroll = ScrollController();
  final _viewpoint = ValueNotifier<double>(0);
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  );
  late final _street = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 10),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _street.value = 0;
    } else {
      if (!_intro.isCompleted) _intro.forward();
      if (!_street.isAnimating) _street.repeat();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _viewpoint.dispose();
    _intro.dispose();
    _street.dispose();
    super.dispose();
  }

  Widget _reveal(double start, Widget child) {
    final progress = _intro.drive(
      CurveTween(curve: Interval(start, 1, curve: Curves.easeOutCubic)),
    );
    return FadeTransition(
      opacity: progress,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .18),
          end: Offset.zero,
        ).animate(progress),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_cream, AppTheme.softPeach, _cream],
          stops: [0, .42, .72],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final width = math.min(bounds.maxWidth, 520.0);
          final heroHeight = math.min(
            width * .82,
            math.max(180.0, bounds.maxHeight * .4),
          );
          return SingleChildScrollView(
            controller: _scroll,
            child: Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: bounds.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 22),
                        child: ScaleTransition(
                          scale: Tween(begin: .72, end: 1.0).animate(
                            _intro.drive(
                              CurveTween(
                                curve: const Interval(
                                  0,
                                  .78,
                                  curve: Curves.easeOutBack,
                                ),
                              ),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/Vivid S-Cart Shopping Icon.png',
                                width: 64,
                                height: 64,
                                cacheWidth: 240,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'ShopiQ',
                                style: GoogleFonts.outfit(
                                  color: _ink,
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _reveal(
                        .08,
                        RepaintBoundary(
                          child: MouseRegion(
                            onHover: (event) => _viewpoint.value =
                                event.localPosition.dx / bounds.maxWidth * 2 -
                                1,
                            onExit: (_) => _viewpoint.value = 0,
                            child: CustomPaint(
                              size: Size(bounds.maxWidth, heroHeight),
                              painter: _NeighbourhoodPainter(
                                _street,
                                _scroll,
                                _viewpoint,
                                MediaQuery.disableAnimationsOf(context),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _reveal(
                                .24,
                                Text.rich(
                                  const TextSpan(
                                    text: 'Local favourites,\n',
                                    children: [
                                      TextSpan(
                                        text: 'delivered.',
                                        style: TextStyle(
                                          color: AppTheme.primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.outfit(
                                    fontSize: (width * .103)
                                        .clamp(28, 46)
                                        .toDouble(),
                                    fontWeight: FontWeight.w800,
                                    height: 1.07,
                                    color: _ink,
                                    letterSpacing: -1.3,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _reveal(
                                .36,
                                Text(
                                  'See what’s in stock at nearby shops and get it delivered to your door.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    height: 1.45,
                                    color: AppTheme.secondaryText,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: (bounds.maxHeight * .042)
                                    .clamp(22, 42)
                                    .toDouble(),
                              ),
                              FilledButton(
                                onPressed: widget.onSignIn,
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  foregroundColor: AppTheme.primaryText,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 17,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(18),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        'Sign In',
                                        style: GoogleFonts.outfit(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    const Icon(
                                      LucideIcons.arrowRight,
                                      size: 21,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              widget.footer,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  color: AppTheme.surface,
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 40,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 510),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'From shop to doorstep',
                          style: GoogleFonts.outfit(
                            color: _ink,
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.8,
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (final (icon, title, text) in const [
                          (
                            LucideIcons.mapPin,
                            'Find a local shop',
                            'Choose a delivery address to explore shops nearby.',
                          ),
                          (
                            LucideIcons.shoppingBag,
                            'Pick your favourites',
                            'Check availability and choose the size or variant you want.',
                          ),
                          (
                            LucideIcons.packageCheck,
                            'Follow your order',
                            'See order updates and manage returns in one place.',
                          ),
                        ])
                          ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 6,
                            ),
                            leading: CircleAvatar(backgroundColor: AppTheme.softPeach, child: Icon(icon, color: AppTheme.primaryDark, size: 21)),
                            title: Text(
                              title,
                              style: GoogleFonts.outfit(
                                color: _ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              text,
                              style: GoogleFonts.outfit(
                                color: AppTheme.secondaryText,
                              ),
                            ),
                          ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: widget.onSignIn,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            foregroundColor: AppTheme.primaryText,
                          ),
                          icon: const Icon(LucideIcons.arrowRight),
                          label: const Text('Sign In'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// One looping street scene, drawn in a 400 × 310 coordinate system.
class _NeighbourhoodPainter extends CustomPainter {
  _NeighbourhoodPainter(this.clock, this.scroll, this.viewpoint, this.reduced)
    : super(
        repaint: reduced ? null : Listenable.merge([clock, scroll, viewpoint]),
      );
  final Animation<double> clock;
  final ScrollController scroll;
  final ValueNotifier<double> viewpoint;
  final bool reduced;
  final _brush = Paint();

  void _box(
    Canvas canvas,
    double x,
    double y,
    double width,
    double height,
    Color color, [
    double radius = 0,
  ]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        Radius.circular(radius),
      ),
      _brush..color = color,
    );
  }

  void _dot(Canvas canvas, double x, double y, double radius, Color color) {
    canvas.drawCircle(Offset(x, y), radius, _brush..color = color);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final phase = clock.value * 2 * math.pi;
    final progress = reduced || !scroll.hasClients
        ? 0.0
        : (scroll.offset / size.height).clamp(0.0, 1.0).toDouble();
    final tilt = reduced ? 0.0 : viewpoint.value + .3 * math.sin(phase);
    final scale = math.min(size.height / 310, size.width / 360);
    final halfWidth = size.width / (2 * scale);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width / 2, size.height);
    canvas.scale(scale);
    canvas.translate(-200, -310);
    canvas.save();
    canvas.translate(-12 * tilt, progress * 85);
    _dot(canvas, 200, 152, 135 + 4 * math.sin(phase), const Color(0xFFFFDA88));
    _dot(canvas, 200, 152, 116, const Color(0xFFFFCE63));
    for (final cloud in [const Offset(66, 85), const Offset(310, 55)]) {
      final x = cloud.dx + 18 * math.sin(phase + cloud.dy);
      _dot(canvas, x, cloud.dy, 16, _cream);
      _dot(canvas, x + 18, cloud.dy + 4, 12, _cream);
      _box(canvas, x - 28, cloud.dy, 65, 13, _cream, 7);
    }
    canvas.restore();
    canvas.save();
    canvas.translate(-6 * tilt, progress * 38);
    for (var index = -3; index <= 3; index++) {
      final x = 180.0 + index * 65;
      final y = 122.0 + (index * 37 % 65);
      _box(canvas, x, y, 59, 250 - y, const Color(0xFFF5BB78), 6);
      for (var window = 0; window < 3; window++) {
        _box(
          canvas,
          x + 8 + window * 16,
          y + 10,
          10,
          18,
          const Color(0xFFFFE6AE),
          3,
        );
      }
    }
    canvas.restore();
    _box(canvas, 200 - halfWidth, 246, halfWidth * 2, 64, _cream);
    _box(
      canvas,
      200 - halfWidth,
      246,
      halfWidth * 2,
      12,
      const Color(0xFFF3D7B1),
    );
    for (final x in [51.0, 343.0]) {
      _box(canvas, x - 5, 177, 10, 70, const Color(0xFF804326), 4);
      _dot(canvas, x, 175, 31, const Color(0xFF397461));
      _dot(canvas, x - 8, 155, 24, const Color(0xFF579778));
      _dot(canvas, x - 17, 165, 12, const Color(0xFF80B280));
    }
    canvas.save();
    canvas.translate(200 + 9 * tilt, 246);
    final perspective = Matrix4.identity()
      ..setEntry(3, 2, .0016)
      ..rotateX(progress * .34)
      ..rotateY(tilt * .22);
    canvas.transform(perspective.storage);
    canvas.translate(-200, -246);
    _box(canvas, 105, 107, 205, 139, const Color(0xFF773D25), 8);
    _store(canvas);
    canvas.restore();
    // A bobbing location marker anchors the scene to the shop.
    canvas.save();
    canvas.translate(
      200 + 17 * tilt,
      52 + 5 * math.sin(phase * 3) - progress * 22,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-19, 12)
        ..lineTo(0, 35)
        ..lineTo(19, 12)
        ..close(),
      _brush..color = _orange,
    );
    _dot(canvas, 0, 0, 22, _orange);
    _dot(canvas, 0, 0, 9, _cream);
    canvas.restore();
    // Wrap offscreen so the rider glides through the centre on first paint.
    final travel = (clock.value + .41) % 1;
    final riderX = 200 + (travel * 2 - 1) * (halfWidth + 68);
    canvas.translate(riderX + 22 * tilt + progress * 90, 279);
    _scooter(canvas, phase);
    canvas.restore();
  }

  void _store(Canvas canvas) {
    _box(canvas, 99, 105, 202, 141, const Color(0xFFB34F25), 8);
    _box(canvas, 106, 120, 188, 126, const Color(0xFFFFAC4D));
    _box(canvas, 118, 160, 98, 71, _ink, 5);
    _box(canvas, 124, 166, 86, 59, const Color(0xFF416360), 2);
    _box(canvas, 227, 157, 55, 89, _ink, 5);
    _box(canvas, 233, 165, 43, 75, const Color(0xFF537975), 3);
    _dot(canvas, 241, 207, 3, const Color(0xFFFFD466));
    for (var index = 0; index < 6; index++) {
      final x = 134.0 + index * 13;
      _dot(canvas, x, 209, 7, index.isEven ? _orange : const Color(0xFFFFD466));
      _box(canvas, x, 200, 6, 4, const Color(0xFF9AC45D), 2);
    }
    _box(canvas, 124, 214, 86, 11, const Color(0xFFBA602E));
    _box(canvas, 104, 100, 192, 15, _ink, 7);
    for (var index = 0; index < 9; index++) {
      final color = index.isEven ? _orange : _cream;
      final x = 83.0 + 26 * index;
      final top = 107.0 + index * 20.67;
      canvas.drawPath(
        Path()
          ..moveTo(top, 107)
          ..lineTo(top + 20.8, 107)
          ..lineTo(x + 26, 144)
          ..lineTo(x, 144)
          ..close(),
        _brush..color = color,
      );
      _box(canvas, x, 132, 26, 26, color, 13);
    }
  }

  void _scooter(Canvas canvas, double phase) {
    canvas.drawOval(
      const Rect.fromLTWH(-59, 9, 118, 12),
      _brush..color = const Color(0x302A1B12),
    );
    for (final x in [-34.0, 34.0]) {
      _dot(canvas, x, 0, 14, _ink);
      _dot(canvas, x, 0, 7, _cream);
      _dot(canvas, x, 0, 3, _orange);
    }
    canvas.translate(0, math.sin(phase * 10) * 1.4);
    _box(canvas, -52, -55, 35, 30, const Color(0xFFF8B336), 4);
    _box(canvas, -39, -55, 9, 14, _cream);
    _box(canvas, -13, -44, 31, 14, _ink, 7);
    _box(canvas, 6, -40, 12, 31, _ink, 6);
    _box(canvas, -17, -68, 24, 32, const Color(0xFF196254), 10);
    _box(canvas, -9, -58, 39, 10, const Color(0xFF288073), 5);
    _dot(canvas, 27, -53, 5, const Color(0xFFFFBD86));
    _dot(canvas, -4, -78, 14, const Color(0xFF9F4829));
    _dot(canvas, 0, -78, 12, const Color(0xFFFFBD86));
    _dot(canvas, 5, -78, 1.6, _ink);
    _box(canvas, -20, -96, 30, 16, _orange, 9);
    _box(canvas, -20, -85, 37, 5, _ink, 2);
    _box(canvas, -42, -32, 47, 9, _ink, 4);
    _box(canvas, -52, -25, 55, 22, _orange, 11);
    _box(canvas, -25, -13, 49, 10, _orange, 5);
    _box(canvas, 20, -49, 15, 44, _orange, 7);
    _box(canvas, 22, -53, 22, 12, _orange, 6);
    _dot(canvas, 41, -47, 5, _cream);
    _box(canvas, -41, -19, 19, 4, _cream, 2);
  }

  @override
  bool shouldRepaint(_NeighbourhoodPainter oldDelegate) =>
      oldDelegate.clock != clock || oldDelegate.reduced != reduced;
}
