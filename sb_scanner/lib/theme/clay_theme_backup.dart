import 'package:flutter/material.dart';

/// 3D Sculpted White & Magenta Clay UI Design System for School Bus Scanner.
///
/// Pure white background with zero background orbs, ambient shapes, or pastel tints.
/// White surfaces use crisp dark outline + single drop shadow (no white glow).
/// 3D cushion gradients provide sculpted depth without gloss.
class ClayColors {
  ClayColors._();

  /// Pure white canvas base - pure #FFFFFF surface.
  static const Color surface = Color(0xFFFFFFFF);

  /// Warm-stone 3D cushion bottom shade for gradient fills.
  static const Color cushionBottom = Color(0xFFDCD9D4);

  /// Soft muted outline color for cards, buttons, bars.
  static const Color cardOutline = Color(0x4D4A2A3B);

  /// Primary magenta accent - full pill magenta #E63278.
  static const Color primary = Color(0xFFE63278);

  /// Primary magenta dark shade for gradients.
  static const Color primaryDark = Color(0xFFA81650);

  /// Pastel pink for badges, header icon tiles - #FFE6F1.
  static const Color pastelPink = Color(0xFFFFE6F1);

  /// Muted text color.
  static const Color text = Color(0xFF2A1824);

  /// Muted color for secondary elements.
  static const Color muted = Color(0xFF6B6B6B);

  /// OK/green color.
  static const Color ok = Color(0xFF3A9E5A);

  /// Bad/danger color.
  static const Color bad = Color(0xFFD32F63);

  /// Bad tint with low opacity.
  static const Color badTint = Color(0xFFFFE3F2);

  /// Solid matte warm rose-pink fill for primary clay buttons (alias for primary).
  static const Color action = Color(0xFFE63278);

  /// Solid matte emerald green for Confirm Boarding.
  static const Color success = Color(0xFF2EB872);

  /// Solid matte danger fill used by destructive clay buttons.
  static const Color danger = Color(0xFFD6336C);

  /// Matte warm-white fill for secondary / soft clay action pills.
  static const Color softActionFill = Color(0xFFFFFFFF);

  /// Matte rose text on the soft secondary clay action pill.
  static const Color softActionText = Color(0xFFD83A79);

  /// Single clean drop shadow for white clay cards - downward shadow only.
  static const BoxShadow cardShadow = BoxShadow(
    color: Color(0x182A1A22),
    offset: Offset(0, 6),
    blurRadius: 14,
  );

  /// Softer muted plum/mauve outline for white/light clay surfaces.
  static const Color cardOutlineSoft = Color(0x4D4A2A3B);

  /// Card fill color for bordered surfaces.
  static const Color cardFill = Color(0xFFFFFFFF);

  /// Card rim light color for 3D cushion effect.
  static const Color cardRimLight = Color(0x47FFFFFF);

  /// Card rim shade color for 3D cushion effect.
  static const Color cardRimShade = Color(0x337A0F3B);

  /// Maroon tint with low opacity.
  static const Color maroonTint = Color(0xFFFFF0F5);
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

  /// Header icon tile radius (14px).
  static const double tile = 14;

  /// Stadium radius for chips, badges and pills.
  static const double pill = 999;
}

/// Soft, matte 3D elevation for white surfaces.
class ClayShadows {
  ClayShadows._();

  /// Subtle downward drop shadow for text fields and inputs.
  /// No outer white glow.
  static const BoxShadow inputShadow = BoxShadow(
    color: Color(0x182A1A22),
    offset: Offset(0, 6),
    blurRadius: 14,
  );

  /// Standard resting depth for white clay surfaces (cards, containers, text fields, dialogs, bottom sheets).
  /// Uses a single clean drop shadow + dark outline (applied via border), NO white glow.
  static const List<BoxShadow> cardElevated = [BoxShadow(
    color: Color(0x182A1A22),
    offset: Offset(0, 6),
    blurRadius: 14,
  )];

  /// Gentle white outer highlight on the top-left of a raised clay surface.
  /// Used ONLY for colored clay surfaces (buttons, chips, badges, icon tiles).
  /// White/light surfaces use [ClayColors.cardShadow] + dark outline instead.
  static const BoxShadow glow = BoxShadow(
    color: Color(0xD9FFFFFF),
    offset: Offset(-4, -4),
    blurRadius: 12,
  );

  /// Soft diffused tinted shadow cast below a raised clay surface.
  static const BoxShadow soft = BoxShadow(
    color: Color(0x229E4770),
    offset: Offset(0, 10),
    blurRadius: 20,
  );

  /// Standard resting depth for colored clay surfaces (buttons, chips, badges, icon tiles).
  /// Includes the white outer glow for the 3D clay effect.
  static const List<BoxShadow> elevated = [soft, glow];

  /// Sunk-in depth used while a clay control is pressed.
  static const List<BoxShadow> pressed = [
    BoxShadow(color: Color(0x1F9E4770), offset: Offset(0, 3), blurRadius: 10),
    BoxShadow(color: Color(0xCCFFFFFF), offset: Offset(-2, -2), blurRadius: 6),
  ];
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

/// Gradients used across the 3D Sculpted White & Magenta Clay Design System.
class AppGradients {
  AppGradients._();

  /// 3D White-to-Warm-Stone cushion gradient for cards, secondary buttons, bars
  /// Top: #FFFFFF (0.0), Bottom: #ECEAE6 → #DCD9D4
  static const LinearGradient whiteCushion = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.62, 1.0],
    colors: [Color(0xFFFFFFFF), Color(0xFFECEAE6), Color(0xFFDCD9D4)],
  );

  /// Primary magenta 3D gradient for action buttons
  /// #E63278 → #A81650
  static const LinearGradient primaryMagenta = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE63278), Color(0xFFB8184E), Color(0xFFA81650)],
  );

  /// Pastel pink gradient for badges, header icon tiles
  /// #FFE6F1 → #F7B8D4
  static const LinearGradient pastelPink = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFE6F1), Color(0xFFEAD6EA), Color(0xFFFAF2F5)],
  );
}

/// Builds the full 3D Sculpted White & Magenta Clay Material theme for sb_scanner.
/// - Pure white scaffold canvas.
/// - 3D white-to-warm-stone cushion gradient for cards, secondary buttons, bars.
/// - Primary magenta 3D gradient for action buttons.
/// - Pastel pink gradients for badges, header icon tiles.
/// - Crisp dark outline + single drop shadow for white/light surfaces (no white glow).
/// - Soft muted outline Border.all(color: Color(0x4D4A2A3B), width: 1.2).
ThemeData buildThemeData() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: ClayColors.surface,
  colorScheme: ColorScheme.fromSeed(
    seedColor: ClayColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: ClayColors.primary,
    secondary: ClayColors.primary,
    surface: ClayColors.surface,
    onPrimary: Colors.white,
    onSurface: ClayColors.text,
    outline: ClayColors.cardOutline,
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: ClayColors.text,
    elevation: 0,
    surfaceTintColor: Colors.transparent,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: ClayColors.primary,
      foregroundColor: Colors.white,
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
      foregroundColor: ClayColors.primary,
      side: BorderSide(color: ClayColors.primary, width: 2),
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ClayRadii.button),
      ),
      textStyle: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: ClayColors.primary,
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
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: ClayColors.surface,
    border: OutlineInputBorder(
      borderSide: BorderSide(color: ClayColors.cardOutline, width: 1.2),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ClayRadii.control),
        bottom: Radius.circular(ClayRadii.control),
      ),
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: ClayColors.cardOutline, width: 1.2),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ClayRadii.control),
        bottom: Radius.circular(ClayRadii.control),
      ),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(color: ClayColors.primary, width: 2),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ClayRadii.control),
        bottom: Radius.circular(ClayRadii.control),
      ),
    ),
    errorBorder: OutlineInputBorder(
      borderSide: BorderSide(color: ClayColors.bad, width: 1.2),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ClayRadii.control),
        bottom: Radius.circular(ClayRadii.control),
      ),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderSide: BorderSide(color: ClayColors.primaryDark, width: 2),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ClayRadii.control),
        bottom: Radius.circular(ClayRadii.control),
      ),
    ),
    disabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: ClayColors.cardOutline.withValues(alpha: 0.5), width: 1.2),
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(ClayRadii.control),
        bottom: Radius.circular(ClayRadii.control),
      ),
    ),
    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: ClayColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    shadowColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ClayRadii.card),
      side: BorderSide(color: ClayColors.cardOutline, width: 1.2),
    ),
  ),
  bottomSheetTheme: BottomSheetThemeData(
    backgroundColor: ClayColors.surface,
    modalBackgroundColor: ClayColors.surface,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    modalElevation: 0,
    shadowColor: Colors.transparent,
    modalBarrierColor: Colors.black.withValues(alpha: 0.25),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(ClayRadii.card)),
      side: BorderSide(color: ClayColors.cardOutline, width: 1.2),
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
  progressIndicatorTheme: ProgressIndicatorThemeData(color: ClayColors.primary),
);