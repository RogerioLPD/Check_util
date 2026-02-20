import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppSpacing {
  // Spacing values
  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double xxl = 48.0;

  // Edge insets shortcuts
  static const EdgeInsets paddingXs = EdgeInsets.all(xs);
  static const EdgeInsets paddingSm = EdgeInsets.all(sm);
  static const EdgeInsets paddingMd = EdgeInsets.all(md);
  static const EdgeInsets paddingLg = EdgeInsets.all(lg);
  static const EdgeInsets paddingXl = EdgeInsets.all(xl);

  // Horizontal padding
  static const EdgeInsets horizontalXs = EdgeInsets.symmetric(horizontal: xs);
  static const EdgeInsets horizontalSm = EdgeInsets.symmetric(horizontal: sm);
  static const EdgeInsets horizontalMd = EdgeInsets.symmetric(horizontal: md);
  static const EdgeInsets horizontalLg = EdgeInsets.symmetric(horizontal: lg);
  static const EdgeInsets horizontalXl = EdgeInsets.symmetric(horizontal: xl);

  // Vertical padding
  static const EdgeInsets verticalXs = EdgeInsets.symmetric(vertical: xs);
  static const EdgeInsets verticalSm = EdgeInsets.symmetric(vertical: sm);
  static const EdgeInsets verticalMd = EdgeInsets.symmetric(vertical: md);
  static const EdgeInsets verticalLg = EdgeInsets.symmetric(vertical: lg);
  static const EdgeInsets verticalXl = EdgeInsets.symmetric(vertical: xl);
}

/// Border radius constants for consistent rounded corners
class AppRadius {
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
}

// =============================================================================
// TEXT STYLE EXTENSIONS
// =============================================================================

/// Extension to add text style utilities to BuildContext
/// Access via context.textStyles
extension TextStyleContext on BuildContext {
  TextTheme get textStyles => Theme.of(this).textTheme;
}

/// Helper methods for common text style modifications
extension TextStyleExtensions on TextStyle {
  /// Make text bold
  TextStyle get bold => copyWith(fontWeight: FontWeight.bold);

  /// Make text semi-bold
  TextStyle get semiBold => copyWith(fontWeight: FontWeight.w600);

  /// Make text medium weight
  TextStyle get medium => copyWith(fontWeight: FontWeight.w500);

  /// Make text normal weight
  TextStyle get normal => copyWith(fontWeight: FontWeight.w400);

  /// Make text light
  TextStyle get light => copyWith(fontWeight: FontWeight.w300);

  /// Add custom color
  TextStyle withColor(Color color) => copyWith(color: color);

  /// Add custom size
  TextStyle withSize(double size) => copyWith(fontSize: size);
}

class LightModeColors {
  static const lightPrimary = Color(0xFF009688);
  static const lightOnPrimary = Color(0xFFFFFFFF);
  static const lightPrimaryContainer = Color(0xFFE0F2F1);
  static const lightOnPrimaryContainer = Color(0xFF00251A);
  static const lightSecondary = Color(0xFF4CAF50);
  static const lightOnSecondary = Color(0xFFFFFFFF);
  static const lightTertiary = Color(0xFF00BCD4);
  static const lightOnTertiary = Color(0xFFFFFFFF);
  static const lightError = Color(0xFFBA1A1A);
  static const lightOnError = Color(0xFFFFFFFF);
  static const lightErrorContainer = Color(0xFFFFDAD6);
  static const lightOnErrorContainer = Color(0xFF410002);
  static const lightInversePrimary = Color(0xFF4DB6AC);
  static const lightShadow = Color(0xFF000000);
  static const lightSurface = Color(0xFFFAFAFA);
  static const lightCheck = Color.fromARGB(255, 107, 107, 107);
  static const lightOnSurface = Color(0xFF1C1C1C);
  static const lightAppBarBackground = Color(0xFFE0F2F1);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFE5E7EB);
  static const lightSuccess = Color(0xFF10B981);
  static const lightOnSuccess = Color(0xFFFFFFFF);
  static const lightWarning = Color(0xFFF59E0B);
  static const lightOnWarning = Color(0xFFFFFFFF);
  static const lightNeutral = Color(0xFF6B7280);
  static const lightOnNeutral = Color(0xFFFFFFFF);
  static const lightBackground = Color(0xFFF7F9FA);
}

class DarkModeColors {
  static const darkPrimary = Color(0xFF4DB6AC);
  static const darkOnPrimary = Color(0xFF00251A);
  static const darkPrimaryContainer = Color(0xFF00695C);
  static const darkOnPrimaryContainer = Color(0xFFE0F2F1);
  static const darkSecondary = Color(0xFF81C784);
  static const darkOnSecondary = Color(0xFF1B5E20);
  static const darkTertiary = Color(0xFF4DD0E1);
  static const darkOnTertiary = Color(0xFF006064);
  static const darkError = Color(0xFFFFB4AB);
  static const darkOnError = Color(0xFF690005);
  static const darkErrorContainer = Color(0xFF93000A);
  static const darkOnErrorContainer = Color(0xFFFFDAD6);
  static const darkInversePrimary = Color(0xFF009688);
  static const darkShadow = Color(0xFF000000);
  static const darkSurface = Color(0xFF121212);
  static const darktCheck = Color.fromARGB(255, 107, 107, 107);
  static const darkOnSurface = Color(0xFFE0E0E0);
  static const darkAppBarBackground = Color(0xFF00695C);
  static const darkCard = Color(0xFF1F2937);
  static const darkBorder = Color(0xFF374151);
  static const darkSuccess = Color(0xFF34D399);
  static const darkOnSuccess = Color(0xFF064E3B);
  static const darkWarning = Color(0xFFFBBF24);
  static const darkOnWarning = Color(0xFF78350F);
  static const darkNeutral = Color(0xFF9CA3AF);
  static const darkOnNeutral = Color(0xFF1F2937);
  static const darkOnSurfaceVariant = Color(0xFFC4C7CF);
}

class FontSizes {
  static const double displayLarge = 57.0;
  static const double displayMedium = 45.0;
  static const double displaySmall = 36.0;
  static const double headlineLarge = 32.0;
  static const double headlineMedium = 24.0;
  static const double headlineSmall = 22.0;
  static const double titleLarge = 22.0;
  static const double titleMedium = 18.0;
  static const double titleSmall = 16.0;
  static const double labelLarge = 16.0;
  static const double labelMedium = 14.0;
  static const double labelSmall = 12.0;
  static const double bodyLarge = 16.0;
  static const double bodyMedium = 14.0;
  static const double bodySmall = 12.0;
}

ThemeData get lightTheme => ThemeData(
      useMaterial3: true,
      extensions: const [
        ProfileTheme.light(),
      ],
      colorScheme: const ColorScheme.light(
        primary: LightModeColors.lightPrimary,
        onPrimary: LightModeColors.lightOnPrimary,
        primaryContainer: LightModeColors.lightPrimaryContainer,
        onPrimaryContainer: LightModeColors.lightOnPrimaryContainer,
        secondary: LightModeColors.lightSecondary,
        onSecondary: LightModeColors.lightOnSecondary,
        tertiary: LightModeColors.lightTertiary,
        onTertiary: LightModeColors.lightOnTertiary,
        error: LightModeColors.lightError,
        onError: LightModeColors.lightOnError,
        errorContainer: LightModeColors.lightErrorContainer,
        onErrorContainer: LightModeColors.lightOnErrorContainer,
        inversePrimary: LightModeColors.lightInversePrimary,
        shadow: LightModeColors.lightShadow,
        surface: LightModeColors.lightSurface,
        onSurface: LightModeColors.lightOnSurface,
      ),
      brightness: Brightness.light,
      scaffoldBackgroundColor: LightModeColors.lightBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: LightModeColors.lightAppBarBackground,
        foregroundColor: LightModeColors.lightOnPrimaryContainer,
        elevation: 0,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.inter(
          fontSize: FontSizes.displayLarge,
          fontWeight: FontWeight.normal,
        ),
        displayMedium: GoogleFonts.inter(
          fontSize: FontSizes.displayMedium,
          fontWeight: FontWeight.normal,
        ),
        displaySmall:
            GoogleFonts.inter(fontSize: FontSizes.displaySmall, fontWeight: FontWeight.w600),
        headlineLarge: GoogleFonts.inter(
          fontSize: FontSizes.headlineLarge,
          fontWeight: FontWeight.normal,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: FontSizes.headlineMedium,
          fontWeight: FontWeight.w500,
        ),
        headlineSmall: GoogleFonts.inter(
          fontSize: FontSizes.headlineSmall,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.inter(fontSize: FontSizes.titleLarge, fontWeight: FontWeight.w500),
        titleMedium:
            GoogleFonts.inter(fontSize: FontSizes.titleMedium, fontWeight: FontWeight.w500),
        titleSmall: GoogleFonts.inter(fontSize: FontSizes.titleSmall, fontWeight: FontWeight.w500),
        labelLarge: GoogleFonts.inter(fontSize: FontSizes.labelLarge, fontWeight: FontWeight.w500),
        labelMedium:
            GoogleFonts.inter(fontSize: FontSizes.labelMedium, fontWeight: FontWeight.w500),
        labelSmall: GoogleFonts.inter(fontSize: FontSizes.labelSmall, fontWeight: FontWeight.w500),
        bodyLarge: GoogleFonts.inter(fontSize: FontSizes.bodyLarge, fontWeight: FontWeight.normal),
        bodyMedium:
            GoogleFonts.inter(fontSize: FontSizes.bodyMedium, fontWeight: FontWeight.normal),
        bodySmall: GoogleFonts.inter(fontSize: FontSizes.bodySmall, fontWeight: FontWeight.normal),
      ),
    );

ThemeData get darkTheme => ThemeData(
      useMaterial3: true,
      extensions: const [
        ProfileTheme.dark(),
      ],
      colorScheme: const ColorScheme.dark(
        primary: DarkModeColors.darkPrimary,
        onPrimary: DarkModeColors.darkOnPrimary,
        primaryContainer: DarkModeColors.darkPrimaryContainer,
        onPrimaryContainer: DarkModeColors.darkOnPrimaryContainer,
        secondary: DarkModeColors.darkSecondary,
        onSecondary: DarkModeColors.darkOnSecondary,
        tertiary: DarkModeColors.darkTertiary,
        onTertiary: DarkModeColors.darkOnTertiary,
        error: DarkModeColors.darkError,
        onError: DarkModeColors.darkOnError,
        errorContainer: DarkModeColors.darkErrorContainer,
        onErrorContainer: DarkModeColors.darkOnErrorContainer,
        inversePrimary: DarkModeColors.darkInversePrimary,
        shadow: DarkModeColors.darkShadow,
        surface: DarkModeColors.darkSurface,
        onSurface: DarkModeColors.darkOnSurface,
      ),
      brightness: Brightness.dark,
      appBarTheme: const AppBarTheme(
        backgroundColor: DarkModeColors.darkAppBarBackground,
        foregroundColor: DarkModeColors.darkOnPrimaryContainer,
        elevation: 0,
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.inter(
          fontSize: FontSizes.displayLarge,
          fontWeight: FontWeight.normal,
        ),
        displayMedium: GoogleFonts.inter(
          fontSize: FontSizes.displayMedium,
          fontWeight: FontWeight.normal,
        ),
        displaySmall:
            GoogleFonts.inter(fontSize: FontSizes.displaySmall, fontWeight: FontWeight.w600),
        headlineLarge: GoogleFonts.inter(
          fontSize: FontSizes.headlineLarge,
          fontWeight: FontWeight.normal,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: FontSizes.headlineMedium,
          fontWeight: FontWeight.w500,
        ),
        headlineSmall: GoogleFonts.inter(
          fontSize: FontSizes.headlineSmall,
          fontWeight: FontWeight.bold,
        ),
        titleLarge: GoogleFonts.inter(fontSize: FontSizes.titleLarge, fontWeight: FontWeight.w500),
        titleMedium:
            GoogleFonts.inter(fontSize: FontSizes.titleMedium, fontWeight: FontWeight.w500),
        titleSmall: GoogleFonts.inter(fontSize: FontSizes.titleSmall, fontWeight: FontWeight.w500),
        labelLarge: GoogleFonts.inter(fontSize: FontSizes.labelLarge, fontWeight: FontWeight.w500),
        labelMedium:
            GoogleFonts.inter(fontSize: FontSizes.labelMedium, fontWeight: FontWeight.w500),
        labelSmall: GoogleFonts.inter(fontSize: FontSizes.labelSmall, fontWeight: FontWeight.w500),
        bodyLarge: GoogleFonts.inter(fontSize: FontSizes.bodyLarge, fontWeight: FontWeight.normal),
        bodyMedium:
            GoogleFonts.inter(fontSize: FontSizes.bodyMedium, fontWeight: FontWeight.normal),
        bodySmall: GoogleFonts.inter(fontSize: FontSizes.bodySmall, fontWeight: FontWeight.normal),
      ),
    );

/// Profile-specific theme values to enable custom dark mode aesthetics
class ProfileTheme extends ThemeExtension<ProfileTheme> {
  final Color gradientStart;
  final Color gradientEnd;
  final Color background;
  final Color surface;
  final Color title;
  final Color subtitle;
  final Color glow;
  final Color accentPrimary;
  final Color accentSuccess;
  final Color accentDanger;
  final Color muted;

  const ProfileTheme({
    required this.gradientStart,
    required this.gradientEnd,
    required this.background,
    required this.surface,
    required this.title,
    required this.subtitle,
    required this.glow,
    required this.accentPrimary,
    required this.accentSuccess,
    required this.accentDanger,
    required this.muted,
  });

  const ProfileTheme.light()
      : gradientStart = const Color(0xFF6B4EFF),
        gradientEnd = const Color(0xFF9F83FF),
        background = LightModeColors.lightBackground,
        surface = Colors.white,
        title = const Color(0xFF1E293B),
        subtitle = const Color(0xFF64748B),
        glow = const Color(0xFF6B4EFF),
        accentPrimary = const Color(0xFF6366F1),
        accentSuccess = const Color(0xFF10B981),
        accentDanger = const Color(0xFFEF4444),
        muted = const Color(0xFF94A3B8);

  const ProfileTheme.dark()
      : gradientStart = const Color(0xFF7AA5FF),
        gradientEnd = const Color(0xFFB09CFF),
        background = DarkModeColors.darkSurface,
        surface = const Color(0xFF23252A),
        title = DarkModeColors.darkOnSurface,
        subtitle = DarkModeColors.darkOnSurfaceVariant,
        glow = const Color(0xFF7AA5FF),
        accentPrimary = const Color(0xFF8EA2F2),
        accentSuccess = const Color(0xFF34D399),
        accentDanger = const Color(0xFFFF6666),
        muted = const Color(0xFF9AA3AF);

  @override
  ProfileTheme copyWith({
    Color? gradientStart,
    Color? gradientEnd,
    Color? background,
    Color? surface,
    Color? title,
    Color? subtitle,
    Color? glow,
    Color? accentPrimary,
    Color? accentSuccess,
    Color? accentDanger,
    Color? muted,
  }) =>
      ProfileTheme(
        gradientStart: gradientStart ?? this.gradientStart,
        gradientEnd: gradientEnd ?? this.gradientEnd,
        background: background ?? this.background,
        surface: surface ?? this.surface,
        title: title ?? this.title,
        subtitle: subtitle ?? this.subtitle,
        glow: glow ?? this.glow,
        accentPrimary: accentPrimary ?? this.accentPrimary,
        accentSuccess: accentSuccess ?? this.accentSuccess,
        accentDanger: accentDanger ?? this.accentDanger,
        muted: muted ?? this.muted,
      );

  @override
  ThemeExtension<ProfileTheme> lerp(ThemeExtension<ProfileTheme>? other, double t) {
    if (other is! ProfileTheme) return this;
    Color lerpColor(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    return ProfileTheme(
      gradientStart: lerpColor(gradientStart, other.gradientStart),
      gradientEnd: lerpColor(gradientEnd, other.gradientEnd),
      background: lerpColor(background, other.background),
      surface: lerpColor(surface, other.surface),
      title: lerpColor(title, other.title),
      subtitle: lerpColor(subtitle, other.subtitle),
      glow: lerpColor(glow, other.glow),
      accentPrimary: lerpColor(accentPrimary, other.accentPrimary),
      accentSuccess: lerpColor(accentSuccess, other.accentSuccess),
      accentDanger: lerpColor(accentDanger, other.accentDanger),
      muted: lerpColor(muted, other.muted),
    );
  }
}
