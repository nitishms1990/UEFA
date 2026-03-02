import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color _gradientCenter = Color(0xFF002A80);
  static const Color _gradientEdge = Color(0xFF001B59);
  static const Color vividCyan = Color(0xFF00D9F7);
  static const Color yesCyan = Color(0xFF00E6FF);
  static const Color noMagenta = Color(0xFFB329FF);

  static const RadialGradient scaffoldGradient = RadialGradient(
    center: Alignment(0, -0.35),
    radius: 1.15,
    colors: <Color>[_gradientCenter, _gradientEdge],
    stops: <double>[0.25, 1.0],
  );

  static ThemeData get themeData {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      textTheme: _textTheme(base.textTheme),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: _baseButtonStyle,
      ),
    );
  }

  static TextTheme _textTheme(TextTheme base) {
    final interTheme = GoogleFonts.interTextTheme(base);
    return interTheme.copyWith(
      displayLarge: interTheme.displayLarge?.copyWith(
        color: Colors.white,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        fontSize: 40,
      ),
      labelMedium: interTheme.labelMedium?.copyWith(
        color: vividCyan,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  static ButtonStyle get yesButtonStyle => _glowButtonStyle(yesCyan);

  static ButtonStyle get noButtonStyle => _glowButtonStyle(noMagenta);

  static ButtonStyle get _baseButtonStyle => ElevatedButton.styleFrom(
        foregroundColor: Colors.white,
        textStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
      );

  static ButtonStyle _glowButtonStyle(Color color) {
    return _baseButtonStyle.copyWith(
      backgroundColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.pressed)) {
          return color.withOpacity(0.85);
        }
        return color;
      }),
      overlayColor: WidgetStateProperty.all<Color>(Colors.white24),
      shadowColor: WidgetStateProperty.all<Color>(color.withOpacity(0.75)),
      elevation: WidgetStateProperty.resolveWith<double>((states) {
        if (states.contains(WidgetState.pressed)) {
          return 4;
        }
        return 12;
      }),
    );
  }

  static List<BoxShadow> glow(Color color) => <BoxShadow>[
        BoxShadow(
          color: color.withOpacity(0.45),
          blurRadius: 32,
          spreadRadius: 1,
        ),
      ];
}
