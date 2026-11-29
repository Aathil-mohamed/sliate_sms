import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

enum AppPaletteMode {
  sliateCosmic,  // Royal Indigo & Amber Gold (SLIATE Institutional)
  auroraEmerald, // Emerald Mint Glass (Fresh & Modern)
  cyberpunk,     // Electric Violet & Neon Pink Glass
  pearlLight,    // Clean Frost White & Sky Blue (Light Mode Glass)
}

class AppPalette {
  final String name;
  final Color primary;
  final Color secondary;
  final Color accent;
  final Color background;
  final Color surfaceGlass;
  final Color textPrimary;
  final Color textSecondary;
  final List<Color> meshColors;
  final Brightness brightness;

  const AppPalette({
    required this.name,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.background,
    required this.surfaceGlass,
    required this.textPrimary,
    required this.textSecondary,
    required this.meshColors,
    required this.brightness,
  });
}

class ThemeProvider extends ChangeNotifier {
  AppPaletteMode _currentMode = AppPaletteMode.sliateCosmic;

  AppPaletteMode get currentMode => _currentMode;

  static final Map<AppPaletteMode, AppPalette> palettes = {
    AppPaletteMode.sliateCosmic: const AppPalette(
      name: 'Cosmic Indigo',
      primary: Color(0xFF2D2680),
      secondary: Color(0xFFF5A623),
      accent: Color(0xFF4A3FB5),
      background: Color(0xFF0C0A24),
      surfaceGlass: Color(0xFF1E1A4A),
      textPrimary: Colors.white,
      textSecondary: Color(0xFFA5A3C7),
      meshColors: [Color(0xFF09071E), Color(0xFF1B164A), Color(0xFF2D2680)],
      brightness: Brightness.dark,
    ),
    AppPaletteMode.auroraEmerald: const AppPalette(
      name: 'Aurora Emerald',
      primary: Color(0xFF00875A),
      secondary: Color(0xFF00E676),
      accent: Color(0xFF00B074),
      background: Color(0xFF061A14),
      surfaceGlass: Color(0xFF0D3327),
      textPrimary: Colors.white,
      textSecondary: Color(0xFF9FD9C3),
      meshColors: [Color(0xFF03120E), Color(0xFF0B2B21), Color(0xFF00593B)],
      brightness: Brightness.dark,
    ),
    AppPaletteMode.cyberpunk: const AppPalette(
      name: 'Cyberpunk Violet',
      primary: Color(0xFF7928CA),
      secondary: Color(0xFFFF0080),
      accent: Color(0xFF9030E8),
      background: Color(0xFF0C0717),
      surfaceGlass: Color(0xFF23143A),
      textPrimary: Colors.white,
      textSecondary: Color(0xFFD4A5E8),
      meshColors: [Color(0xFF080410), Color(0xFF1D0E30), Color(0xFF421254)],
      brightness: Brightness.dark,
    ),
    AppPaletteMode.pearlLight: const AppPalette(
      name: 'Frosted Pearl',
      primary: Color(0xFF3A36DB),
      secondary: Color(0xFF00B4D8),
      accent: Color(0xFF5350E9),
      background: Color(0xFFF2F5FB),
      surfaceGlass: Colors.white,
      textPrimary: Color(0xFF1A1A2E),
      textSecondary: Color(0xFF6B6B8A),
      meshColors: [Color(0xFFE8EEF8), Color(0xFFF4F7FC), Color(0xFFE2EAF8)],
      brightness: Brightness.light,
    ),
  };

  AppPalette get activePalette => palettes[_currentMode]!;

  void setPalette(AppPaletteMode mode) {
    if (_currentMode != mode) {
      _currentMode = mode;
      notifyListeners();
    }
  }

  ThemeData get themeData {
    final p = activePalette;
    final isDark = p.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: ColorScheme(
        brightness: p.brightness,
        primary: p.primary,
        onPrimary: Colors.white,
        secondary: p.secondary,
        onSecondary: Colors.black,
        error: const Color(0xFFE74C3C),
        onError: Colors.white,
        surface: p.background,
        onSurface: p.textPrimary,
      ),
      scaffoldBackgroundColor: p.background,
      textTheme: GoogleFonts.poppinsTextTheme(
        isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme,
      ).apply(
        bodyColor: p.textPrimary,
        displayColor: p.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: p.textPrimary,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: p.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        color: p.surfaceGlass.withValues(alpha: isDark ? 0.25 : 0.7),
      ),
    );
  }
}
