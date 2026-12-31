import 'package:material_ui/material_ui.dart';

/// The spring from the UI and UX guide: drops, bounces, flicks and the
/// settle of a card that has been let go. `damping` below critical, so
/// things land with a small overshoot instead of stopping dead.
const bouncySpring = SpringDescription(mass: 1, stiffness: 300, damping: 18);

abstract final class GFonts {
  // Families (must match pubspec.yaml)
  static const String inter = 'Inter';
  static const String rogue = 'Rogue';

  static const String heading = 'Fredoka';
  static const String body = 'Nunito';

  // Inter weights
  static const FontWeight regular = FontWeight.w400;
  static const FontWeight semiBold = FontWeight.w600;
  static const FontWeight bold = FontWeight.w700;
  static const FontWeight extraBold = FontWeight.w800;
}

/// Palette from the UI and UX guide.
///
/// Almond Cream is the page, white cards sit on it, and Ink Black is for text
/// and the main button. Spruce, olive and mauve mark players and states;
/// always pair a colour with a word or icon. Characters and stickers are
/// allowed to use bright colours of their own.
abstract final class GColors {
  static const cream = Color(0xFFF1DAC4);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0D0C1D);
  static const spruce = Color(0xFF214E34);
  static const olive = Color(0xFF5C7457);
  static const mauve = Color(0xFF754F44);

  /// Dark mode tokens from the guide.
  static const darkPage = Color(0xFF0D0C1D);
  static const darkCard = Color(0xFF1B1A2E);
  static const darkInk = Color(0xFFF1DAC4);

  /// Lighter accents so coloured text keeps its contrast on the dark page.
  static const darkSpruce = Color(0xFF9CC9AC);
  static const darkMauve = Color(0xFFE0A090);
}

/// The five type styles in the guide. Sizes are logical pixels; heights are
/// line-height multiples. Inter is bundled in `assets/fonts/`.
abstract final class GText {
  static const display = TextStyle(
    fontSize: 88,
    height: 96 / 88,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
  );
  static const headline = TextStyle(
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w800,
  );
  static const title = TextStyle(
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w700,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 24 / 16,
    fontWeight: FontWeight.w400,
  );
  static const label = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
  );
  static const hg = TextStyle(fontFamily: GFonts.rogue, fontSize: 12);
}

/// Spacing steps from the guide.
abstract final class GSpace {
  static const double none = 0;
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
}

/// Corner radii from the guide.
abstract final class GRadius {
  static const double card = 24;
  static const double sheet = 32;
  static const double field = 20;
  static const double pill = 999;
}

ThemeData gwarereLight() {
  const scheme = ColorScheme.light(
    primary: GColors.ink,
    onPrimary: GColors.white,
    secondary: GColors.spruce,
    onSecondary: GColors.white,
    tertiary: GColors.olive,
    onTertiary: GColors.white,
    error: GColors.mauve,
    onError: GColors.white,
    surface: GColors.white,
    onSurface: GColors.ink,
  );

  return _buildTheme(
    scheme: scheme,
    page: GColors.cream,
  );
}

ThemeData gwarereDark() {
  const scheme = ColorScheme.dark(
    primary: GColors.darkInk,
    onPrimary: GColors.darkPage,
    secondary: GColors.darkSpruce,
    onSecondary: GColors.darkPage,
    tertiary: GColors.olive,
    onTertiary: GColors.white,
    error: GColors.darkMauve,
    onError: GColors.darkPage,
    surface: GColors.darkCard,
    onSurface: GColors.darkInk,
  );

  return _buildTheme(
    scheme: scheme,
    page: GColors.darkPage,
  );
}

ThemeData _buildTheme({
  required ColorScheme scheme,
  required Color page,
}) {
  final textTheme = const TextTheme(
    displayLarge: GText.display,
    headlineMedium: GText.headline,
    titleMedium: GText.title,
    bodyMedium: GText.body,
    labelLarge: GText.label,
    headlineSmall: GText.title,
    titleLarge: GText.title,
    bodyLarge: GText.body,
    labelMedium: GText.label,
    labelSmall: GText.label,
  ).apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

  OutlineInputBorder fieldBorder(Color color, [double width = 2]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(GRadius.field),
        borderSide: BorderSide(color: color, width: width),
      );

  final noBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(GRadius.field),
    borderSide: BorderSide.none,
  );

  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: page,
    fontFamily: GFonts.heading,
    textTheme: textTheme,
    cardTheme: CardThemeData(
      color: scheme.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(GRadius.card),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: GText.label.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.onSurface,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: const StadiumBorder(),
        textStyle: GText.label.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: GText.body.copyWith(
        color: scheme.onSurface.withValues(alpha: 0.5),
      ),
      border: noBorder,
      enabledBorder: noBorder,
      focusedBorder: fieldBorder(scheme.onSurface, 2),
      disabledBorder: fieldBorder(
        scheme.onSurface.withValues(alpha: 0.25),
        2,
      ),
      errorBorder: fieldBorder(scheme.error, 2),
      focusedErrorBorder: fieldBorder(scheme.error, 2),
      errorStyle: GText.label.copyWith(color: scheme.error),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      showDragHandle: true,
      dragHandleColor: scheme.onSurface.withValues(alpha: 0.3),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(GRadius.sheet),
        ),
      ),
    ),
  );
}
