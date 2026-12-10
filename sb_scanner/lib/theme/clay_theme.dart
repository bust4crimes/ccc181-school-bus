import 'package:flutter/material.dart';

/// Sculpted claymorphism palette for the School Bus Scanner design system.
///
/// Every clay surface sits on a pure white canvas and gets its volume from three
/// coordinated layers: a soft top-to-bottom cushion gradient, a crisp inner rim
/// (top-left white highlight, bottom-right plum shade) and a diffused tinted
/// drop shadow. There are no dark outlines and no glossy specular highlights,
/// so body copy stays sharp on every surface.
class ClayColors {
  ClayColors._();

  /// Pure white canvas behind every clay screen.
  static const Color blush = Color(0xFFFFFFFF);

  /// Clean near-white clay surface (#FFFBFD) for cards, pills and sheets.
  static const Color surface = Color(0xFFFFFBFD);

  /// Pure white surface for raised white pills and secondary clay buttons.
  static const Color softSurface = Color(0xFFFFFFFF);

  /// Near-white fill for text fields and recessed controls.
  static const Color fieldFill = Color(0xFFFFFBFD);

  /// Blush-pink accent fill with subtle warmth (#F8D6E7) for selected chips,
  /// the STUDENT role pill and the header icon tile. Slightly richer than
  /// primarySoft to give cards a warmer base that makes the 3D shadow pop.
  static const Color primarySoft = Color(0xFFF8D6E7);

  /// Rose ink (#D83A79) used for accent text and icons.
  static const Color primary = Color(0xFFE63278);

  /// Deep rose ink for high-contrast accents.
  static const Color primaryDark = Color(0xFFA81650);

  /// Brand magenta accent (#EA4B8B) used for bars, tints and highlights.
  /// Not used as a primary fill in the scanner; kept for compatibility.
  static const Color action = Color(0xFFEA4B8B);

  /// Solid matte rose fill for primary clay button.
  static const Color actionFill = Color(0xFFD93470);

  /// Solid matte emerald green (#2EB872) used for status copy and badges.
  static const Color success = Color(0xFF2EB872);

  /// Solid matte danger fill used by destructive clay buttons.
  static const Color danger = Color(0xFFD6336C);

  /// Solid matte warm rose-pink fill for primary clay buttons (alias for primary).
  static const Color successFill = Color(0xFF1B8B55);

  /// Pure white fill for secondary / soft clay action pills.
  static const Color softActionFill = Color(0xFFFFFFFF);

  /// Rose text on the soft secondary clay action pill.
  static const Color softActionText = Color(0xFFD83A79);

  /// Firm white inner highlight along the top-left rim of a light surface.
  static const Color cardRimLight = Color(0xE6FFFFFF);

  /// Warm-plum inner shadow along the bottom-right rim of a light surface.
  static const Color cardFill = Color(0xFFFFFBFD);
  static const Color cardOutline = Color(0x4D4A2A3B);
  /// Matches the 3D surface gradient bottom shade.
  static const Color cardRimShade = Color(0x4D4A2A3B);

  /// Firm white inner highlight along the top-left rim of a colored surface.
  static const Color actionRimLight = Color(0x66FFFFFF);

  /// Deep plum inner shadow along the bottom-right rim of a colored surface.
  static const Color actionRimShade = Color(0x4D7A0F3B);

  /// Crisp hairline highlight traced along the very top edge of a surface.
  static const Color edgeHighlight = Color(0xF2FFFFFF);

  /// Crisp hairline shade traced along the very bottom edge of a surface.
  static const Color edgeShade = Color(0x338C2D59);

  /// High-contrast charcoal ink for clay card copy.
  static const Color text = Color(0xFF231920);
  static const Color muted = Color(0xFF6B6B6B);
  static const ok = Color(0xFF3A9E5A);
  static const bad = Color(0xFFD32F63);
  static const badTint = Color(0xFFFFE3F2);
  static const maroonTint = Color(0xFFFFF0F5);

  /// Pure warm-stone 3D cushion bottom shade for gradient fills.
  static const Color cushionBottom = Color(0xFFDCD9D4);

  /// Single clean drop shadow for white clay cards.
  /// Dark color, small offset, minimal blur - no white outer glow.
  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x182A1A22),
    offset: Offset(0, 6),
    blurRadius: 14,
  );

  /// Deep diffused tinted shadow cast below a raised clay surface.
  static const BoxShadow soft = BoxShadow(
    color: Color(0x339E4770),
    offset: Offset(0, 10),
    blurRadius: 20,
  );

  /// Wider ambient shadow that grounds the surface without a hard band.
  static const BoxShadow ambient = BoxShadow(
    color: Color(0x1F9E4770),
    offset: Offset(0, 18),
    blurRadius: 32,
    spreadRadius: -6,
  );

  /// Compact shadow for small icon tiles and badges.
  static const BoxShadow tile = BoxShadow(
    color: Color(0x269E4770),
    offset: Offset(0, 6),
    blurRadius: 12,
    spreadRadius: -1,
  );
}

/// Corner radii used across the design system.
class ClayRadii {
  ClayRadii._();

  /// Large puffy card radius (28px).
  static const double card = 28;

  /// Compact card radius (28px), kept aligned with [card].
  static const double cardSmall = 28;

  /// Recessed control radius.
  static const double control = 24;

  /// Primary button radius (30px).
  static const double button = 30;

  /// Puffy rounded-square icon tile radius (16px).
  static const double tile = 16;

  /// Stadium radius for chips, badges and pills.
  static const double pill = 999;
}

/// 3D elevation for white surfaces.
class ClayShadows {
  ClayShadows._();

  /// Single clean drop shadow for white clay cards.
  /// Dark color, small offset, minimal blur - no white outer glow.
  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x182A1A22),
    offset: Offset(0, 6),
    blurRadius: 14,
  );

  /// Single clean drop shadow for text fields and inputs.
  /// No outer white glow.
  static const BoxShadow inputShadow = BoxShadow(
    color: Color(0x182A1A22),
    offset: Offset(0, 6),
    blurRadius: 14,
  );

  /// Deep diffused tinted shadow cast below a raised clay surface.
  static const BoxShadow soft = BoxShadow(
    color: Color(0x339E4770),
    offset: Offset(0, 10),
    blurRadius: 20,
  );

  /// Wider ambient shadow that grounds the surface without a hard band.
  static const BoxShadow ambient = BoxShadow(
    color: Color(0x1F9E4770),
    offset: Offset(0, 18),
    blurRadius: 32,
    spreadRadius: -6,
  );

  /// Compact shadow for small icon tiles and badges.
  static const BoxShadow tile = BoxShadow(
    color: Color(0x269E4770),
    offset: Offset(0, 6),
    blurRadius: 12,
    spreadRadius: -1,
  );

  /// Standard resting depth for white clay surfaces (cards, containers, text fields, dialogs, bottom sheets).
  /// Uses a single clean drop shadow + dark outline (applied via border), NO white glow.
  static const List<BoxShadow> cardElevated = [];

  /// Standard resting depth for colored clay surfaces (buttons, chips, badges, icon tiles).
  /// Depth comes from the 3D cushion gradient alone - no outer white glow.
  static const List<BoxShadow> buttonElevated = [];

  /// Sunk-in depth used while a clay control is pressed.
  static const List<BoxShadow> pressed = [
    BoxShadow(color: Color(0x269E4770), offset: Offset(0, 3), blurRadius: 10),
    BoxShadow(color: Color(0xCCFFFFFF), offset: Offset(-2, -2), blurRadius: 6),
  ];
}

/// Gradients used across the 3D Sculpted White & Magenta Clay Design System.

class ClayGradients {
  ClayGradients._();

  /// Soft top-to-bottom cushion for clay buttons and icon tiles.
  ///
  /// The middle stop is the readable base fill, the top is lifted toward light
  /// and the bottom sinks into shade, so the surface reads as a molded clay
  /// cushion instead of a flat rectangle.
  static LinearGradient cushion(
    Color base, {
    double lift = 0.12,
    double sink = 0.14,
  }) {
    final hsl = HSLColor.fromColor(base);
    final top = hsl
        .withLightness((hsl.lightness + lift).clamp(0.0, 1.0).toDouble())
        .toColor();
    final bottom = hsl
        .withLightness((hsl.lightness - sink).clamp(0.0, 1.0).toDouble())
        .toColor();
    return LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [top, base, bottom],
      stops: const [0.0, 0.45, 1.0],
    );
  }

  /// Card cushion gradient with the exact 3D sculpted shading.
  /// Clean pure white at the top (#FFFFFF) transitioning into a visible,
  /// sculpted warm-plum/gray 3D shade along the bottom curve (#EFE3E9 ? #DFCCD6),
  /// matching the exact 3D depth of the Log In button.
  static const LinearGradient card = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFECEAE6), Color(0xFFDCD9D4)],
    stops: [0.0, 0.62, 1.0],
  );

  /// White-to-blush cushion for the secondary clay button.
  static const LinearGradient soft = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFFFFF), Color(0xFFECEAE6), Color(0xFFDCD9D4)],
    stops: [0.0, 0.45, 1.0],
  );

  /// Primary magenta 3D gradient for action buttons
  /// #E63278 → #A81650
  static const LinearGradient primaryMagenta = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE63278), Color(0xFFA81650)],
    stops: [0.0, 1.0],
  );

  /// Pastel pink gradient for badges, header icon tiles
  /// #FFE6F1 → #F7B8D4
  static const LinearGradient pastelPink = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFE6F1), Color(0xFFB8D4F2)],
  );
}

/// Typography helpers for the clay design system.
class ClayText {
  ClayText._();

  static const TextStyle heading = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    color: ClayColors.text,
    height: 1.2,
    letterSpacing: -0.4,
  );

  static const TextStyle headingMedium = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: ClayColors.text,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: ClayColors.muted,
    height: 1.5,
  );

  static const TextStyle body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: ClayColors.text,
    height: 1.45,
  );

  static const TextStyle label = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.bold,
    color: ClayColors.muted,
    letterSpacing: 0.6,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: ClayColors.text,
  );
}

/// Builds the full molded claymorphic Material theme for sb_scanner.
///
/// - Pure white scaffold canvas so clay cards pop.
/// - Molded surfaces with cushion gradients and crisp inner rims, no outlines.
/// - Borderless inputs, tactile clay buttons, dialogs and bottom sheets.
ThemeData buildClayTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(
    seedColor: ClayColors.action,
    brightness: Brightness.light,
  ).copyWith(
    primary: ClayColors.actionFill,
    secondary: ClayColors.primary,
    surface: ClayColors.surface,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    foregroundColor: ClayColors.text,
    elevation: 0,
    scrolledUnderElevation: 0,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: ClayColors.actionFill,
      disabledBackgroundColor: ClayColors.primary.withValues(alpha: 0.28),
      disabledForegroundColor: Colors.white.withValues(alpha: 0.85),
      elevation: 0,
      shadowColor: Colors.transparent,
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ClayRadii.button),
      ),
      textStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: 0.2,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: ClayColors.softActionText,
      backgroundColor: ClayColors.softActionFill,
      side: BorderSide.none,
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ClayRadii.button),
      ),
      textStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: ClayColors.softActionText,
        letterSpacing: 0.2,
      ),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: ClayColors.primary,
      textStyle: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: ClayColors.primary,
      ),
    ),
  ),
  inputDecorationTheme: const InputDecorationTheme(
    filled: true,
    fillColor: ClayColors.fieldFill,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: ClayColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 12,
    shadowColor: ClayShadows.soft.color,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ClayRadii.card),
      side: BorderSide(color: ClayColors.cardOutline, width: 1.2),
    ),
  ),
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: ClayColors.surface,
    modalBackgroundColor: ClayColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 12,
    modalElevation: 12,
    shadowColor: ClayShadows.soft.color,
    modalBarrierColor: Colors.black.withValues(alpha: 0.25),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ClayRadii.card)),
    ),
  ),
  bottomNavigationBarTheme: BottomNavigationBarThemeData(
    backgroundColor: ClayColors.surface,
    selectedItemColor: ClayColors.primary,
    unselectedItemColor: ClayColors.muted,
    elevation: 0,
    type: BottomNavigationBarType.fixed,
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: ClayColors.surface,
    contentTextStyle: const TextStyle(
      color: ClayColors.text,
      fontWeight: FontWeight.w600,
    ),
    behavior: SnackBarBehavior.floating,
  ),
  progressIndicatorTheme: ProgressIndicatorThemeData(color: ClayColors.action),
);