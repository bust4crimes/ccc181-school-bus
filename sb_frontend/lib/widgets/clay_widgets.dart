import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/clay_theme.dart';

/// Visual style variants for the matte clay button family.
enum ClayButtonVariant { primary, secondary, outline, danger, success }

/// Cushioned 3D clay button with a stadium shape and an [AnimatedScale]
/// press-down effect.
///
/// Colored variants (primary, success, danger) wear a molded top-to-bottom
/// cushion gradient with the classic clay glow. White variants (secondary,
/// outline) use a clean white fill with crisp dark outline + single drop shadow
/// (no white glow/fade).
class ClayButton extends StatefulWidget {
  const ClayButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.variant = ClayButtonVariant.primary,
    this.height = 54,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final ClayButtonVariant variant;
  final double height;

  @override
  State<ClayButton> createState() => _ClayButtonState();
}

class _ClayButtonState extends State<ClayButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    late final Gradient fillGradient;
    late final Color textColor;
    late final Color rimLightColor;
    late final Color rimShadeColor;
    late final List<BoxShadow> shadows;
    late final bool addBorder;

    switch (widget.variant) {
      case ClayButtonVariant.primary:
        fillGradient = ClayGradients.cushion(ClayColors.actionFill);
        textColor = Colors.white;
        rimLightColor = ClayColors.actionRimLight;
        rimShadeColor = ClayColors.actionRimShade;
        shadows = _pressed ? ClayShadows.pressed : ClayShadows.cardElevated;
        addBorder = false;
        break;
      case ClayButtonVariant.success:
        fillGradient = ClayGradients.cushion(ClayColors.successFill);
        textColor = Colors.white;
        rimLightColor = ClayColors.actionRimLight;
        rimShadeColor = ClayColors.actionRimShade;
        shadows = _pressed ? ClayShadows.pressed : ClayShadows.cardElevated;
        addBorder = false;
        break;
      case ClayButtonVariant.danger:
        fillGradient = ClayGradients.cushion(ClayColors.danger);
        textColor = Colors.white;
        rimLightColor = ClayColors.actionRimLight;
        rimShadeColor = ClayColors.actionRimShade;
        shadows = _pressed ? ClayShadows.pressed : ClayShadows.cardElevated;
        addBorder = false;
        break;
      case ClayButtonVariant.secondary:
      case ClayButtonVariant.outline:
        fillGradient = ClayGradients.soft;
        textColor = ClayColors.softActionText;
        rimLightColor = ClayColors.cardRimLight;
        rimShadeColor = ClayColors.cardRimShade;
        shadows = _pressed ? ClayShadows.pressed : ClayShadows.cardElevated;
        addBorder = true;
        break;
    }

    return Listener(
      onPointerDown: (_) {
        if (widget.onPressed != null && !_pressed) {
          setState(() => _pressed = true);
        }
      },
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: _ClayActionButton(
          height: widget.height,
          onPressed: widget.onPressed,
          pressed: _pressed,
          fillGradient: fillGradient,
          textColor: textColor,
          rimLightColor: rimLightColor,
          rimShadeColor: rimShadeColor,
          shadows: shadows,
          addBorder: addBorder,
          child: widget.child,
        ),
      ),
    );
  }
}

/// Molded clay action surface shared by every [ClayButton] variant.
class _ClayActionButton extends StatelessWidget {
  const _ClayActionButton({
    required this.height,
    required this.onPressed,
    required this.pressed,
    required this.fillGradient,
    required this.textColor,
    required this.rimLightColor,
    required this.rimShadeColor,
    required this.shadows,
    required this.addBorder,
    required this.child,
  });

  final double height;
  final VoidCallback? onPressed;
  final bool pressed;
  final Gradient fillGradient;
  final Color textColor;
  final Color rimLightColor;
  final Color rimShadeColor;
  final List<BoxShadow> shadows;
  final bool addBorder;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = ClayRadii.button;

    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(radius),
          splashColor: Colors.white.withValues(alpha: 0.18),
          highlightColor: Colors.transparent,
          child: _ClayBeveledSurface(
            height: height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            borderRadius: radius,
            gradient: fillGradient,
            boxShadow: shadows,
            rimLightColor: rimLightColor,
            rimShadeColor: rimShadeColor,
            rimLightWidth: 16,
            rimShadeWidth: 18,
            rimBlur: 6,
            addBorder: addBorder,
            child: DefaultTextStyle(
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: textColor,
                letterSpacing: 0.2,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Large molded clay card with generous rounded corners, a cushion gradient fill
/// and a crisp dark outline + single clean drop shadow (no white glow/fade).
class ClayCard extends StatelessWidget {
  const ClayCard({
    super.key,
    this.padding = const EdgeInsets.all(20),
    this.margin,
    this.borderRadius = ClayRadii.card,
    this.width,
    this.boxShadow,
    required this.child,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double? width;
  final BoxShadow? boxShadow;

  @override
  Widget build(BuildContext context) {
    // If a single boxShadow is provided, wrap it in a list; otherwise use the default
    final effectiveShadow = boxShadow != null ? [boxShadow!] : ClayShadows.cardElevated;
    return ClayContainer(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      gradient: ClayGradients.card,
      boxShadow: effectiveShadow,
      width: width,
      child: child,
      addBorder: true,
    );
  }
}

/// Molded clay surface container with super-rounded corners, a cushion gradient
/// fill and a soft 3D cushion. White/light surfaces get a crisp dark outline
/// + single drop shadow; colored surfaces keep the original clay glow.
class ClayContainer extends StatelessWidget {
  const ClayContainer({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.margin,
    this.borderRadius = ClayRadii.card,
    this.color,
    this.gradient,
    this.boxShadow = ClayShadows.cardElevated,
    this.width,
    this.addBorder = false,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final Color? color;
  final Gradient? gradient;
  final List<BoxShadow> boxShadow;
  final double? width;
  final bool addBorder;

  @override
  Widget build(BuildContext context) {
    return _ClayBeveledSurface(
      padding: padding,
      margin: margin,
      borderRadius: borderRadius,
      color: color,
      gradient: gradient,
      boxShadow: boxShadow,
      width: width,
      child: child,
      addBorder: addBorder,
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
    this.margin,
    this.height,
    this.width,
    this.alignment,
    this.color,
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

/// Rounded-square puffy clay tile for header icons and small badges.
/// Wears a molded rose cushion, a crisp 16px radius and a compact drop shadow.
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

/// Tactile molded clay filter pill: selected = soft-pink cushion gradient with
/// checkmark (keeps classic clay glow), unselected = clean white fill with
/// crisp dark outline + single drop shadow (no white glow/fade).
class ClayChip extends StatefulWidget {
  const ClayChip({
    super.key,
    required this.label,
    required this.selected,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  State<ClayChip> createState() => _ClayChipState();
}

class _ClayChipState extends State<ClayChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final isWhiteSurface = !selected;
    return Listener(
      onPointerDown: (_) {
        if (widget.onTap != null && !_pressed) {
          setState(() => _pressed = true);
        }
      },
      onPointerUp: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      onPointerCancel: (_) {
        if (_pressed) setState(() => _pressed = false);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          child: _ClayBeveledSurface(
            borderRadius: ClayRadii.pill,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            gradient: selected ? ClayGradients.cushion(ClayColors.primarySoft) : ClayGradients.soft,
            boxShadow: _pressed
                ? ClayShadows.pressed
                : isWhiteSurface
                    ? ClayShadows.cardElevated
                    : ClayShadows.cardElevated,
            rimLightWidth: 10,
            rimShadeWidth: 12,
            rimBlur: 4,
            rimLightColor: ClayColors.cardRimLight,
            rimShadeColor: ClayColors.cardRimShade,
            addBorder: isWhiteSurface,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(Icons.check, size: 15, color: ClayColors.primary),
                  const SizedBox(width: 6),
                ],
                if (widget.icon != null) ...[
                  Icon(
                    widget.icon,
                    size: 16,
                    color: selected ? ClayColors.primary : ClayColors.muted,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  widget.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? ClayColors.primary : ClayColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Molded clay status badge pill (AVAILABLE / ENDED / session states).
/// Colored badges keep classic clay glow; white/light badges get crisp dark
/// outline + single drop shadow (no white glow/fade).
class ClayBadge extends StatelessWidget {
  const ClayBadge({
    super.key,
    required this.label,
    this.color,
    this.backgroundColor,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
  });

  final String label;
  final Color? color;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;

  bool get _isWhiteSurface {
    final bg = backgroundColor ?? ClayColors.surface;
    // Consider light surfaces: primarySoft, blush, surface, softSurface, fieldFill, badTint, maroonTint
    return bg == ClayColors.primarySoft ||
        bg == ClayColors.blush ||
        bg == ClayColors.surface ||
        bg == ClayColors.softSurface ||
        bg == ClayColors.fieldFill ||
        bg == ClayColors.badTint ||
        bg == ClayColors.maroonTint;
  }

  @override
  Widget build(BuildContext context) {
    final isWhiteSurface = _isWhiteSurface;
    return _ClayBeveledSurface(
      borderRadius: ClayRadii.pill,
      padding: padding,
      gradient: backgroundColor != null
          ? ClayGradients.cushion(backgroundColor!)
          : ClayGradients.soft,
      boxShadow: isWhiteSurface ? ClayShadows.cardElevated : ClayShadows.cardElevated,
      rimLightWidth: 8,
      rimShadeWidth: 10,
      rimBlur: 3,
      rimLightColor: ClayColors.cardRimLight,
      rimShadeColor: ClayColors.cardRimShade,
      addBorder: isWhiteSurface,
      child: Text(
        label,
        style: TextStyle(
          color: color ?? ClayColors.primary,
          fontWeight: FontWeight.bold,
          fontSize: 11,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// Molded clay text field: a clean white fill with crisp dark outline + single
/// drop shadow (no white glow/fade). The Material field itself is transparent
/// so the clay surface owns the whole visual.
class ClayTextField extends StatelessWidget {
  final TextEditingController controller;
  final InputDecoration decoration;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onFieldSubmitted;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final List<TextInputFormatter>? inputFormatters;
  final bool readOnly;
  final bool autocorrect;
  final TextInputType? keyboardType;
  final int maxLines;
  final TextAlign textAlign;

  const ClayTextField({
    super.key,
    required this.controller,
    required this.decoration,
    this.validator,
    this.onFieldSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.textInputAction,
    this.inputFormatters,
    this.readOnly = false,
    this.autocorrect = true,
    this.keyboardType,
    this.maxLines = 1,
    this.textAlign = TextAlign.start,
  });

  @override
  Widget build(BuildContext context) {
    // The clay surface owns the fill and cushion; the Material field itself is
    // transparent and fully borderless.
    final fieldDecoration = decoration.copyWith(
      filled: false,
      fillColor: Colors.transparent,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      disabledBorder: InputBorder.none,
    );

    return _ClayBeveledSurface(
      borderRadius: ClayRadii.control,
      color: ClayColors.cardFill,
      boxShadow: ClayShadows.cardElevated,
      rimLightWidth: 14,
      rimShadeWidth: 16,
      rimBlur: 5,
      rimLightColor: ClayColors.cardRimLight,
      rimShadeColor: ClayColors.cardRimShade,
      addBorder: true,
      child: TextFormField(
        controller: controller,
        decoration: fieldDecoration,
        validator: validator,
        onFieldSubmitted: onFieldSubmitted == null
            ? null
            : (value) => onFieldSubmitted!(value),
        textCapitalization: textCapitalization,
        autofillHints: autofillHints,
        textInputAction: textInputAction,
        inputFormatters: inputFormatters,
        readOnly: readOnly,
        autocorrect: autocorrect,
        keyboardType: keyboardType,
        maxLines: maxLines,
        textAlign: textAlign,
      ),
    );
  }
}

/// Molded clay modal dialog with crisp dark outline + single drop shadow
/// (no white glow/fade).
class ClayDialog extends StatelessWidget {
  const ClayDialog({
    super.key,
    this.title,
    this.content,
    this.actions,
    this.actionsAlignment,
    this.contentPadding,
  });

  final Widget? title;
  final Widget? content;
  final List<Widget>? actions;
  final MainAxisAlignment? actionsAlignment;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: ClayColors.cardFill,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ClayRadii.card),
        side: BorderSide(color: ClayColors.cardOutline, width: 1.2),
      ),
      title: title,
      content: content,
      actions: actions,
      actionsAlignment: actionsAlignment,
      contentPadding: contentPadding ?? const EdgeInsets.fromLTRB(24, 8, 24, 8),
    );
  }
}

/// Molded clay modal bottom sheet with crisp dark outline + single drop shadow
/// (no white glow/fade). Rounded top corners (28px).
Future<T?> showClayBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: ClayColors.cardFill,
    barrierColor: Colors.black.withValues(alpha: 0.25),
    elevation: 0,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ClayRadii.card)),
      side: BorderSide(color: ClayColors.cardOutline, width: 1.2),
    ),
    builder: builder,
  );
}