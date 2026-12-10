import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/clay_theme.dart';
import '../widgets/clay_widgets.dart';

/// Full-screen startup splash with a hand-drawn bus driving along a road.
///
/// The scene is rendered entirely with a [CustomPainter], so it needs no image
/// or animation assets. The layout scales down on small phones and stays
/// centred on wide web/tablet viewports.
class BusLoadingScreen extends StatefulWidget {
  const BusLoadingScreen({
    super.key,
    this.title = 'School Bus',
    this.subtitle = 'Your campus. Your ride.',
    this.message = 'Preparing your trips…',
    this.badge,
  });

  final String title;
  final String subtitle;
  final String message;
  final String? badge;

  @override
  State<BusLoadingScreen> createState() => _BusLoadingScreenState();
}

class _BusLoadingScreenState extends State<BusLoadingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion == _reduceMotion) return;
    _reduceMotion = reduceMotion;
    if (reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          color: Color(0xFFFFFBFD),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.badge != null) ...[
                      ClayBadge(
                        label: widget.badge!,
                        color: ClayColors.primary,
                        backgroundColor: ClayColors.primarySoft,
                      ),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: ClayText.heading,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle,
                      textAlign: TextAlign.center,
                      style: ClayText.subtitle,
                    ),
                    const SizedBox(height: 20),
                    Semantics(
                      label: 'Loading',
                      child: AspectRatio(
                        aspectRatio: 2.0,
                        child: RepaintBoundary(
                          child: AnimatedBuilder(
                            animation: _controller,
                            builder: (context, _) {
                              return CustomPaint(
                                painter: _BusRoadPainter(
                                  progress: _reduceMotion
                                      ? 0.25
                                      : _controller.value,
                                ),
                                child: const SizedBox.expand(),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _AnimatedDots(
                          animation: _controller,
                          animate: !_reduceMotion,
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ClayColors.muted,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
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
  }
}

/// Rounded-square puffy clay tile for header icons and small badges.
class ClayIconTile extends StatelessWidget {
  const ClayIconTile({
    super.key,
    required this.child,
    this.size = 36,
    this.borderRadius = ClayRadii.tile,
    this.color = ClayColors.primarySoft,
  });

  final Widget child;
  final double size;
  final double borderRadius;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _ClayBeveledSurface(
      width: size,
      height: size,
      alignment: Alignment.center,
      borderRadius: borderRadius,
      gradient: ClayGradients.cushion(color),
      boxShadow: [ClayShadows.tile],
      rimLightWidth: 10,
      rimShadeWidth: 12,
      rimBlur: 4,
      rimLightColor: ClayColors.cardRimLight,
      rimShadeColor: ClayColors.cardRimShade,
      child: child,
    );
  }
}

/// Shared molded clay surface: cushion gradient fill, deep drop shadow + ambient,
/// gentle top-left outer highlight, and a crisp four-layer inner cushion
/// (wide top-left highlight, wide bottom-right shade, hairline top edge,
/// hairline bottom edge). The center stays completely clean so text remains sharp.
/// White/light surfaces get a crisp dark outline + single drop shadow (no white glow).
class _ClayBeveledSurface extends StatelessWidget {
  const _ClayBeveledSurface({
    required this.borderRadius,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.height,
    this.width,
    this.alignment,
    this.color = Colors.transparent,
    this.gradient,
    this.boxShadow = ClayShadows.cardElevated,
    this.rimLightColor = ClayColors.cardRimLight,
    this.rimShadeColor = ClayColors.cardRimShade,
    this.rimLightWidth = 16,
    this.rimShadeWidth = 18,
    this.rimBlur = 6,
    this.addBorder = false,
  });

  final double borderRadius;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double? height;
  final double? width;
  final AlignmentGeometry? alignment;
  final Color? color;
  final Gradient? gradient;
  final List<BoxShadow> boxShadow;
  final Color rimLightColor;
  final Color rimShadeColor;
  final double rimLightWidth;
  final double rimShadeWidth;
  final double rimBlur;
  final bool addBorder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: CustomPaint(
        painter: _ClayInnerCushionPainter(
          borderRadius: borderRadius,
          rimLightColor: rimLightColor,
          rimShadeColor: rimShadeColor,
          rimLightWidth: rimLightWidth,
          rimShadeWidth: rimShadeWidth,
          rimBlur: rimBlur,
        ),
        child: Container(
          height: height,
          width: width,
          alignment: alignment,
          padding: padding,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: color ?? (addBorder ? ClayColors.cardFill : null),
            gradient: gradient,
            borderRadius: BorderRadius.circular(borderRadius),
            boxShadow: boxShadow,
            border: addBorder
                ? Border.all(color: ClayColors.cardOutline, width: 1.2)
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Paints the molded inner cushion of a clay surface:
/// 1) wide blurred plum shade stroke, bottom-right-weighted — the inner shadow
/// 2) blurred white highlight stroke, top-left-weighted — the inner highlight
/// 3) crisp 1.2px top-edge highlight (vertical white→transparent gradient)
/// 4) crisp 1.2px bottom-edge shade (vertical plum→transparent)
/// All layers are clipped to the rounded rect so the center stays clean and text
/// never picks up any tint at the padding boundary.
class _ClayInnerCushionPainter extends CustomPainter {
  const _ClayInnerCushionPainter({
    required this.borderRadius,
    required this.rimLightColor,
    required this.rimShadeColor,
    required this.rimLightWidth,
    required this.rimShadeWidth,
    required this.rimBlur,
  });

  final double borderRadius;
  final Color rimLightColor;
  final Color rimShadeColor;
  final double rimLightWidth;
  final double rimShadeWidth;
  final double rimBlur;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final shortestSide = size.shortestSide;
    final radius = borderRadius > shortestSide / 2
        ? shortestSide / 2
        : borderRadius;
    final rect = Offset.zero & size;
    final rRect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.save();
    canvas.clipRRect(rRect);

    // Sit the cushion just inside the rim so the rounded silhouette stays
    // crisp while the feathered light and shade read as a soft 3D puff.
    final rim = rRect.deflate(1.0);

    // 1) Wide blurred inner shade (bottom-right)
    final shadePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [rimShadeColor.withValues(alpha: 0), rimShadeColor],
        stops: const [0.28, 1.0],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimShadeWidth
      ..isAntiAlias = true
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, rimBlur);
    canvas.drawRRect(rim, shadePaint);

    // 2) Wide blurred inner light (top-left)
    final lightPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [rimLightColor, rimLightColor.withValues(alpha: 0)],
        stops: const [0.0, 0.65],
      ).createShader(rect)
      ..style = PaintingStyle.stroke
      ..strokeWidth = rimLightWidth
      ..isAntiAlias = true
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, rimBlur * 0.85);
    canvas.drawRRect(rim, lightPaint);

    // 3) Crisp hairline top-edge highlight
    final topEdgeRect = Rect.fromLTWH(0, 0, size.width, 1.2);
    final topEdgePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [ClayColors.edgeHighlight, ClayColors.edgeHighlight.withValues(alpha: 0)],
      ).createShader(topEdgeRect)
      ..style = PaintingStyle.fill;
    canvas.drawRect(topEdgeRect, topEdgePaint);

    // 4) Crisp hairline bottom-edge shade
    final bottomEdgeRect = Rect.fromLTWH(0, size.height - 1.2, size.width, 1.2);
    final bottomEdgePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [ClayColors.edgeShade.withValues(alpha: 0), ClayColors.edgeShade],
      ).createShader(bottomEdgeRect)
      ..style = PaintingStyle.fill;
    canvas.drawRect(bottomEdgeRect, bottomEdgePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ClayInnerCushionPainter oldDelegate) {
    return oldDelegate.borderRadius != borderRadius ||
        oldDelegate.rimLightColor != rimLightColor ||
        oldDelegate.rimShadeColor != rimShadeColor ||
        oldDelegate.rimLightWidth != rimLightWidth ||
        oldDelegate.rimShadeWidth != rimShadeWidth ||
        oldDelegate.rimBlur != rimBlur;
  }
}

/// Animated dots for the bus loading screen.
class _AnimatedDots extends StatelessWidget {
  const _AnimatedDots({required this.animation, required this.animate});

  final Animation<double> animation;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate) return const _Dots(value: 0);
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) => _Dots(value: animation.value),
    );
  }
}

/// Dots shown during bus loading animation.
class _Dots extends StatelessWidget {
  const _Dots({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final phase = (value + index * 0.2) % 1.0;
        final pulse = (1 - ((phase - 0.5).abs() * 2))
            .clamp(0.0, 1.0)
            .toDouble();
        final opacity = 0.25 + 0.75 * pulse;
        return Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: ClayColors.primary.withValues(alpha: opacity),
            shape: BoxShape.circle,
          ),
        );
      }),
    );
  }
}

/// Paints the molded road and bus scene for the bus loading screen.
class _BusRoadPainter extends CustomPainter {
  _BusRoadPainter({required this.progress});

  final double progress;

  @override
  bool shouldRepaint(_BusRoadPainter oldDelegate) => oldDelegate.progress != progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width;
    final h = size.height;
    final t = progress;
    final twoPi = math.pi * 2;

    // Soft sun and drifting clouds in the sky.
    canvas.drawCircle(
      Offset(w * 0.82, h * 0.17),
      h * 0.11,
      Paint()..color = ClayColors.primary.withValues(alpha: 0.10),
    );
    canvas.drawCircle(
      Offset(w * 0.82, h * 0.17),
      h * 0.055,
      Paint()..color = ClayColors.primary.withValues(alpha: 0.16),
    );
    _paintCloud(
      canvas,
      Offset((w * 0.16 + t * w * 0.06) % (w + 60) - 30, h * 0.18),
      h * 0.09,
    );
    _paintCloud(
      canvas,
      Offset((w * 0.55 + t * w * 0.03) % (w + 70) - 35, h * 0.10),
      h * 0.06,
    );

    // Road surface.
    final roadTop = h * 0.72;
    final roadBottom = h * 0.96;
    final roadRRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.02, roadTop, w * 0.98, roadBottom),
      Radius.circular(h * 0.06),
    );
    canvas.drawRRect(
      roadRRect,
      Paint()..color = ClayColors.text.withValues(alpha: 0.07),
    );
    canvas.drawRRect(
      roadRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ClayColors.cardOutline,
    );

    // Scrolling centre dashes give the road its sense of motion.
    final laneY = roadTop + (roadBottom - roadTop) * 0.52;
    final dashWidth = w * 0.075;
    final gap = w * 0.05;
    final period = dashWidth + gap;
    final dashOffset = (t * period * 2.4) % period;
    final dashPaint = Paint()..color = ClayColors.surface.withValues(alpha: 0.9);
    for (var x = -period + dashOffset; x < w + period; x += period) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, laneY - 1.5, dashWidth, 3),
          const Radius.circular(2),
        ),
        dashPaint,
      );
    }

    // Route markers above the road.
    final markerY = roadTop - h * 0.045;
    for (var i = 0; i < 7; i++) {
      final x = w * 0.06 + i * (w * 0.15);
      final active = ((i / 7 + t) % 1.0) < 0.14;
      canvas.drawCircle(
        Offset(x, markerY),
        active ? h * 0.016 : h * 0.009,
        Paint()
          ..color = (active ? ClayColors.primary : ClayColors.cardOutline).withValues(
            alpha: 0.9,
          ),
      );
    }

    // Bus geometry. The wheels rest on the road and the body sits above them.
    final busW = (w * 0.38).clamp(110.0, 230.0).toDouble();
    final busH = busW * 0.46;
    final wheelR = busH * 0.17;
    final wheelCenterY = roadTop - wheelR;
    final bodyBottom = wheelCenterY + wheelR * 0.5;
    final bodyTop = bodyBottom - busH;
    final sway = math.sin(t * twoPi) * w * 0.012;
    final bob = math.sin(t * twoPi * 2) * h * 0.004;
    final busLeft = (w - busW) / 2 + sway;
    final bodyRect = Rect.fromLTWH(busLeft, bodyTop + bob, busW, busH);

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(busLeft + busW * 0.5, roadTop + h * 0.025),
        width: busW * 0.92,
        height: h * 0.035,
      ),
      Paint()..color = ClayColors.text.withValues(alpha: 0.12),
    );

    // Motion lines trailing behind the bus.
    final linePaint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = h * 0.012;
    for (var i = 0; i < 3; i++) {
      final phase = (t * 2 + i * 0.33) % 1.0;
      final lineY = bodyTop + busH * (0.25 + i * 0.2) + bob;
      final lineLength = busW * (0.10 + 0.06 * (i % 2));
      final lineX = busLeft - busW * 0.12 - phase * busW * 0.18;
      linePaint.color = ClayColors.primary.withValues(alpha: 0.18 * (1 - phase));
      canvas.drawLine(
        Offset(lineX, lineY),
        Offset(lineX - lineLength, lineY),
        linePaint,
      );
    }

    // Bus body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(bodyRect, Radius.circular(busH * 0.24)),
      Paint()..color = ClayColors.primary,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          bodyRect.left + busW * 0.04,
          bodyTop + bob + busH * 0.06,
          busW * 0.92,
          busH * 0.10,
        ),
        Radius.circular(busH * 0.06),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );

    // Windows.
    final windowPaint = Paint()..color = ClayColors.surface.withValues(alpha: 0.9);
    final windowTop = bodyTop + bob + busH * 0.22;
    final windowHeight = busH * 0.34;
    final windowWidth = busW * 0.13;
    final windowGap = busW * 0.025;
    var windowX = busLeft + busW * 0.08;
    for (var i = 0; i < 3; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(windowX, windowTop, windowWidth, windowHeight),
          Radius.circular(busH * 0.05),
        ),
        windowPaint,
      );
      windowX += windowWidth + windowGap;
    }

    // Windshield (the bus faces right).
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          busLeft + busW * 0.58,
          windowTop,
          busW * 0.30,
          windowHeight,
        ),
        Radius.circular(busH * 0.08),
      ),
      windowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          busLeft + busW * 0.61,
          windowTop + busH * 0.04,
          busW * 0.10,
          windowHeight * 0.55,
        ),
        Radius.circular(busH * 0.04),
      ),
      Paint()..color = ClayColors.primary.withValues(alpha: 0.12),
    );

    // Door.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          busLeft + busW * 0.46,
          bodyTop + bob + busH * 0.60,
          busW * 0.10,
          busH * 0.34,
        ),
        Radius.circular(busH * 0.04),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );

    // Bumper and headlight.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          busLeft + busW * 0.80,
          bodyBottom + bob - busH * 0.10,
          busW * 0.15,
          busH * 0.10,
        ),
        Radius.circular(busH * 0.04),
      ),
      Paint()..color = ClayColors.primaryDark,
    );
    canvas.drawCircle(
      Offset(busLeft + busW * 0.94, bodyBottom + bob - busH * 0.22),
      busH * 0.045,
      Paint()..color = const Color(0xFFFFE9A8),
    );

    // Wheels with rotating spokes.
    final tyrePaint = Paint()..color = Colors.black;
    final rimPaint = Paint()..color = Colors.white.withValues(alpha: 0.85);
    final hubPaint = Paint()..color = ClayColors.primaryDark;
    final angle = t * twoPi * 3;
    _paintWheel(
      canvas,
      Offset(busLeft + busW * 0.22, wheelCenterY),
      wheelR,
      angle,
      tyrePaint,
      rimPaint,
      hubPaint,
    );
    _paintWheel(
      canvas,
      Offset(busLeft + busW * 0.76, wheelCenterY),
      wheelR,
      angle,
      tyrePaint,
      rimPaint,
      hubPaint,
    );
  }

  void _paintWheel(
    Canvas canvas,
    Offset center,
    double radius,
    double angle,
    Paint tyre,
    Paint rim,
    Paint hub,
  ) {
    canvas.drawCircle(center, radius, tyre);
    canvas.drawCircle(center, radius * 0.62, rim);
    canvas.drawCircle(center, radius * 0.20, hub);
    final spokePaint = Paint()
      ..color = hub.color
      ..strokeWidth = radius * 0.16
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 3; i++) {
      final a = angle + i * math.pi / 3;
      final direction = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        center + direction * radius * 0.22,
        center + direction * radius * 0.52,
        spokePaint,
      );
    }
  }

  void _paintCloud(Canvas canvas, Offset center, double radius) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.75);
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(
      center.translate(radius * 0.9, radius * 0.18),
      radius * 0.72,
      paint,
    );
    canvas.drawCircle(
      center.translate(-radius * 0.9, radius * 0.22),
      radius * 0.62,
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: center.translate(0, radius * 0.55),
          width: radius * 3.1,
          height: radius * 1.1,
        ),
        Radius.circular(radius),
      ),
      paint,
    );
  }
}