import 'package:flutter/material.dart';

class MarscholrTheme extends ThemeExtension<MarscholrTheme> {
  // Brand Colors
  final Color brand;
  final Color brand50;
  final Color brand100;
  final Color brand200;
  final Color brand300;
  final Color brand400;
  final Color brand500;
  final Color brand600;
  final Color brand700;
  final Color brand800;
  final Color brand900;
  final Color brandForeground;

  // Complementary Colors
  final Color coral;
  final Color coralForeground;
  final Color amber;
  final Color amberForeground;
  final Color emerald;
  final Color emeraldForeground;
  final Color purple;
  final Color purpleForeground;

  // Accent Colors
  final Color accentBlue;
  final Color accentMint;
  final Color accentBeige;
  final Color accentCoral;

  // System Colors
  final Color chart1;
  final Color chart2;
  final Color chart3;
  final Color chart4;
  final Color chart5;

  // Glass Morphism
  final double glassBlur;
  final Color glassBorder;
  final Color cardGlassBorder;

  // Neon Effects
  final Color neonGlowColor;

  const MarscholrTheme({
    required this.brand,
    required this.brand50,
    required this.brand100,
    required this.brand200,
    required this.brand300,
    required this.brand400,
    required this.brand500,
    required this.brand600,
    required this.brand700,
    required this.brand800,
    required this.brand900,
    required this.brandForeground,
    required this.coral,
    required this.coralForeground,
    required this.amber,
    required this.amberForeground,
    required this.emerald,
    required this.emeraldForeground,
    required this.purple,
    required this.purpleForeground,
    required this.accentBlue,
    required this.accentMint,
    required this.accentBeige,
    required this.accentCoral,
    required this.chart1,
    required this.chart2,
    required this.chart3,
    required this.chart4,
    required this.chart5,
    required this.glassBlur,
    required this.glassBorder,
    required this.cardGlassBorder,
    required this.neonGlowColor,
  });

  // Light theme (not currently used since app is dark)
  factory MarscholrTheme.light() {
    return MarscholrTheme(
      brand: const Color(0xFF25AABB),
      brand50: const Color(0xFFF0F9FA),
      brand100: const Color(0xFFD9F1F4),
      brand200: const Color(0xFFB3E3E9),
      brand300: const Color(0xFF9DD3DD),
      brand400: const Color(0xFF67C7D3),
      brand500: const Color(0xFF25AABB),
      brand600: const Color(0xFF1E8A96),
      brand700: const Color(0xFF176A71),
      brand800: const Color(0xFF10494C),
      brand900: const Color(0xFF092A27),
      brandForeground: Colors.white,
      coral: const Color(0xFFE04B44),
      coralForeground: Colors.white,
      amber: const Color(0xFFD3CEBB),
      amberForeground: const Color(0xFF333333),
      emerald: const Color(0xFFCAE5E0),
      emeraldForeground: const Color(0xFF333333),
      purple: const Color(0xFF9DD3DD),
      purpleForeground: const Color(0xFF333333),
      accentBlue: const Color(0xFF9DD3DD),
      accentMint: const Color(0xFFCAE5E0),
      accentBeige: const Color(0xFFD3CEBB),
      accentCoral: const Color(0xFFE04B44),
      chart1: const Color(0xFF25AABB),
      chart2: const Color(0xFFFF6B6B),
      chart3: const Color(0xFFFFA500),
      chart4: const Color(0xFF10B981),
      chart5: const Color(0xFF8B5CF6),
      glassBlur: 10.0,
      glassBorder: const Color(0x1AFFFFFF),
      cardGlassBorder: const Color(0x1AFFFFFF),
      neonGlowColor: const Color(0xFF00D4FF),
    );
  }

  // Dark theme (used in the app)
  factory MarscholrTheme.dark() {
    return MarscholrTheme(
      brand: const Color(0xFF25AABB),
      brand50: const Color(0xFF092A27),
      brand100: const Color(0xFF10494C),
      brand200: const Color(0xFF176A71),
      brand300: const Color(0xFF1E8A96),
      brand400: const Color(0xFF25AABB),
      brand500: const Color(0xFF67C7D3),
      brand600: const Color(0xFF9DD3DD),
      brand700: const Color(0xFFB3E3E9),
      brand800: const Color(0xFFD9F1F4),
      brand900: const Color(0xFFF0F9FA),
      brandForeground: Colors.white,
      coral: const Color(0xFFE04B44),
      coralForeground: Colors.white,
      amber: const Color(0xFFD3CEBB),
      amberForeground: Colors.black,
      emerald: const Color(0xFFCAE5E0),
      emeraldForeground: Colors.black,
      purple: const Color(0xFF9DD3DD),
      purpleForeground: Colors.black,
      accentBlue: const Color(0xFF9DD3DD),
      accentMint: const Color(0xFFCAE5E0),
      accentBeige: const Color(0xFFD3CEBB),
      accentCoral: const Color(0xFFE04B44),
      chart1: const Color(0xFF25AABB),
      chart2: const Color(0xFFFF8A8A),
      chart3: const Color(0xFFFFB84D),
      chart4: const Color(0xFF34D399),
      chart5: const Color(0xFFA78BFA),
      glassBlur: 20.0,
      glassBorder: const Color(0x1AFFFFFF),
      cardGlassBorder: const Color(0x1AFFFFFF),
      neonGlowColor: const Color(0xFF00D4FF),
    );
  }

  @override
  ThemeExtension<MarscholrTheme> copyWith({
    Color? brand,
    Color? brand50,
    Color? brand100,
    Color? brand200,
    Color? brand300,
    Color? brand400,
    Color? brand500,
    Color? brand600,
    Color? brand700,
    Color? brand800,
    Color? brand900,
    Color? brandForeground,
    Color? coral,
    Color? coralForeground,
    Color? amber,
    Color? amberForeground,
    Color? emerald,
    Color? emeraldForeground,
    Color? purple,
    Color? purpleForeground,
    Color? accentBlue,
    Color? accentMint,
    Color? accentBeige,
    Color? accentCoral,
    Color? chart1,
    Color? chart2,
    Color? chart3,
    Color? chart4,
    Color? chart5,
    double? glassBlur,
    Color? glassBorder,
    Color? cardGlassBorder,
    Color? neonGlowColor,
  }) {
    return MarscholrTheme(
      brand: brand ?? this.brand,
      brand50: brand50 ?? this.brand50,
      brand100: brand100 ?? this.brand100,
      brand200: brand200 ?? this.brand200,
      brand300: brand300 ?? this.brand300,
      brand400: brand400 ?? this.brand400,
      brand500: brand500 ?? this.brand500,
      brand600: brand600 ?? this.brand600,
      brand700: brand700 ?? this.brand700,
      brand800: brand800 ?? this.brand800,
      brand900: brand900 ?? this.brand900,
      brandForeground: brandForeground ?? this.brandForeground,
      coral: coral ?? this.coral,
      coralForeground: coralForeground ?? this.coralForeground,
      amber: amber ?? this.amber,
      amberForeground: amberForeground ?? this.amberForeground,
      emerald: emerald ?? this.emerald,
      emeraldForeground: emeraldForeground ?? this.emeraldForeground,
      purple: purple ?? this.purple,
      purpleForeground: purpleForeground ?? this.purpleForeground,
      accentBlue: accentBlue ?? this.accentBlue,
      accentMint: accentMint ?? this.accentMint,
      accentBeige: accentBeige ?? this.accentBeige,
      accentCoral: accentCoral ?? this.accentCoral,
      chart1: chart1 ?? this.chart1,
      chart2: chart2 ?? this.chart2,
      chart3: chart3 ?? this.chart3,
      chart4: chart4 ?? this.chart4,
      chart5: chart5 ?? this.chart5,
      glassBlur: glassBlur ?? this.glassBlur,
      glassBorder: glassBorder ?? this.glassBorder,
      cardGlassBorder: cardGlassBorder ?? this.cardGlassBorder,
      neonGlowColor: neonGlowColor ?? this.neonGlowColor,
    );
  }

  @override
  ThemeExtension<MarscholrTheme> lerp(
    ThemeExtension<MarscholrTheme>? other,
    double t,
  ) {
    if (other is! MarscholrTheme) {
      return this;
    }
    return MarscholrTheme(
      brand: Color.lerp(brand, other.brand, t)!,
      brand50: Color.lerp(brand50, other.brand50, t)!,
      brand100: Color.lerp(brand100, other.brand100, t)!,
      brand200: Color.lerp(brand200, other.brand200, t)!,
      brand300: Color.lerp(brand300, other.brand300, t)!,
      brand400: Color.lerp(brand400, other.brand400, t)!,
      brand500: Color.lerp(brand500, other.brand500, t)!,
      brand600: Color.lerp(brand600, other.brand600, t)!,
      brand700: Color.lerp(brand700, other.brand700, t)!,
      brand800: Color.lerp(brand800, other.brand800, t)!,
      brand900: Color.lerp(brand900, other.brand900, t)!,
      brandForeground: Color.lerp(brandForeground, other.brandForeground, t)!,
      coral: Color.lerp(coral, other.coral, t)!,
      coralForeground: Color.lerp(coralForeground, other.coralForeground, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      amberForeground: Color.lerp(amberForeground, other.amberForeground, t)!,
      emerald: Color.lerp(emerald, other.emerald, t)!,
      emeraldForeground:
          Color.lerp(emeraldForeground, other.emeraldForeground, t)!,
      purple: Color.lerp(purple, other.purple, t)!,
      purpleForeground:
          Color.lerp(purpleForeground, other.purpleForeground, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      accentMint: Color.lerp(accentMint, other.accentMint, t)!,
      accentBeige: Color.lerp(accentBeige, other.accentBeige, t)!,
      accentCoral: Color.lerp(accentCoral, other.accentCoral, t)!,
      chart1: Color.lerp(chart1, other.chart1, t)!,
      chart2: Color.lerp(chart2, other.chart2, t)!,
      chart3: Color.lerp(chart3, other.chart3, t)!,
      chart4: Color.lerp(chart4, other.chart4, t)!,
      chart5: Color.lerp(chart5, other.chart5, t)!,
      glassBlur: (glassBlur + (other.glassBlur - glassBlur) * t),
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      cardGlassBorder: Color.lerp(cardGlassBorder, other.cardGlassBorder, t)!,
      neonGlowColor: Color.lerp(neonGlowColor, other.neonGlowColor, t)!,
    );
  }
}
