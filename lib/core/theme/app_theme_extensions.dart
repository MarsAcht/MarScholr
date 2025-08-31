import 'package:flutter/material.dart';
import 'dart:ui' show lerpDouble;

class AppSpacing extends ThemeExtension<AppSpacing> {
  final double xxs;
  final double xs;
  final double s;
  final double m;
  final double l;

  const AppSpacing({
    required this.xxs,
    required this.xs,
    required this.s,
    required this.m,
    required this.l,
  });

  @override
  AppSpacing copyWith({double? xxs, double? xs, double? s, double? m, double? l}) =>
      AppSpacing(
        xxs: xxs ?? this.xxs,
        xs: xs ?? this.xs,
        s: s ?? this.s,
        m: m ?? this.m,
        l: l ?? this.l,
      );

  @override
  AppSpacing lerp(ThemeExtension<AppSpacing>? other, double t) {
    if (other is! AppSpacing) return this;
    return AppSpacing(
      xxs: lerpDouble(xxs, other.xxs, t)!,
      xs: lerpDouble(xs, other.xs, t)!,
      s: lerpDouble(s, other.s, t)!,
      m: lerpDouble(m, other.m, t)!,
      l: lerpDouble(l, other.l, t)!,
    );
  }
}

class AppRadius extends ThemeExtension<AppRadius> {
  final double s;
  final double m;
  final double l;
  final double xl;
  final double xxl;

  const AppRadius({
    required this.s,
    required this.m,
    required this.l,
    required this.xl,
    required this.xxl,
  });

  @override
  AppRadius copyWith({double? s, double? m, double? l, double? xl, double? xxl}) =>
      AppRadius(
        s: s ?? this.s,
        m: m ?? this.m,
        l: l ?? this.l,
        xl: xl ?? this.xl,
        xxl: xxl ?? this.xxl,
      );

  @override
  AppRadius lerp(ThemeExtension<AppRadius>? other, double t) {
    if (other is! AppRadius) return this;
    return AppRadius(
      s: lerpDouble(s, other.s, t)!,
      m: lerpDouble(m, other.m, t)!,
      l: lerpDouble(l, other.l, t)!,
      xl: lerpDouble(xl, other.xl, t)!,
      xxl: lerpDouble(xxl, other.xxl, t)!,
    );
  }
}

class AppSizes extends ThemeExtension<AppSizes> {
  final double headerHeight;
  final double toolbarHeight;
  final double controlHeight;
  final double sidebarCollapsedWidth;
  final double sidebarExpandedWidth;
  final double iconXs;
  final double iconS;
  final double iconM;
  final double iconL;
  final double iconXl;

  const AppSizes({
    required this.headerHeight,
    required this.toolbarHeight,
    required this.controlHeight,
    required this.sidebarCollapsedWidth,
    required this.sidebarExpandedWidth,
    required this.iconXs,
    required this.iconS,
    required this.iconM,
    required this.iconL,
    required this.iconXl,
  });

  @override
  AppSizes copyWith({
    double? headerHeight,
    double? toolbarHeight,
    double? controlHeight,
    double? sidebarCollapsedWidth,
    double? sidebarExpandedWidth,
    double? iconXs,
    double? iconS,
    double? iconM,
    double? iconL,
    double? iconXl,
  }) => AppSizes(
        headerHeight: headerHeight ?? this.headerHeight,
        toolbarHeight: toolbarHeight ?? this.toolbarHeight,
        controlHeight: controlHeight ?? this.controlHeight,
        sidebarCollapsedWidth: sidebarCollapsedWidth ?? this.sidebarCollapsedWidth,
        sidebarExpandedWidth: sidebarExpandedWidth ?? this.sidebarExpandedWidth,
        iconXs: iconXs ?? this.iconXs,
        iconS: iconS ?? this.iconS,
        iconM: iconM ?? this.iconM,
        iconL: iconL ?? this.iconL,
        iconXl: iconXl ?? this.iconXl,
      );

  @override
  AppSizes lerp(ThemeExtension<AppSizes>? other, double t) {
    if (other is! AppSizes) return this;
    return AppSizes(
      headerHeight: lerpDouble(headerHeight, other.headerHeight, t)!,
      toolbarHeight: lerpDouble(toolbarHeight, other.toolbarHeight, t)!,
      controlHeight: lerpDouble(controlHeight, other.controlHeight, t)!,
      sidebarCollapsedWidth: lerpDouble(sidebarCollapsedWidth, other.sidebarCollapsedWidth, t)!,
      sidebarExpandedWidth: lerpDouble(sidebarExpandedWidth, other.sidebarExpandedWidth, t)!,
      iconXs: lerpDouble(iconXs, other.iconXs, t)!,
      iconS: lerpDouble(iconS, other.iconS, t)!,
      iconM: lerpDouble(iconM, other.iconM, t)!,
      iconL: lerpDouble(iconL, other.iconL, t)!,
      iconXl: lerpDouble(iconXl, other.iconXl, t)!,
    );
  }
}

class AppDurations extends ThemeExtension<AppDurations> {
  final Duration fast;

  const AppDurations({required this.fast});

  @override
  AppDurations copyWith({Duration? fast}) => AppDurations(fast: fast ?? this.fast);

  @override
  AppDurations lerp(ThemeExtension<AppDurations>? other, double t) {
    if (other is! AppDurations) return this;
    return AppDurations(
      fast: Duration(
        milliseconds: lerpDouble(fast.inMilliseconds.toDouble(), other.fast.inMilliseconds.toDouble(), t)!.round(),
      ),
    );
  }
}

class AppAlpha extends ThemeExtension<AppAlpha> {
  final double a05;
  final double a10;
  final double a20;
  final double a30;
  final double a40;
  final double a50;
  final double a60;
  final double a70;
  final double a80;

  const AppAlpha({
    required this.a05,
    required this.a10,
    required this.a20,
    required this.a30,
    required this.a40,
    required this.a50,
    required this.a60,
    required this.a70,
    required this.a80,
  });

  @override
  AppAlpha copyWith({
    double? a05,
    double? a10,
    double? a20,
    double? a30,
    double? a40,
    double? a50,
    double? a60,
    double? a70,
    double? a80,
  }) => AppAlpha(
        a05: a05 ?? this.a05,
        a10: a10 ?? this.a10,
        a20: a20 ?? this.a20,
        a30: a30 ?? this.a30,
        a40: a40 ?? this.a40,
        a50: a50 ?? this.a50,
        a60: a60 ?? this.a60,
        a70: a70 ?? this.a70,
        a80: a80 ?? this.a80,
      );

  @override
  AppAlpha lerp(ThemeExtension<AppAlpha>? other, double t) {
    if (other is! AppAlpha) return this;
    return AppAlpha(
      a05: lerpDouble(a05, other.a05, t)!,
      a10: lerpDouble(a10, other.a10, t)!,
      a20: lerpDouble(a20, other.a20, t)!,
      a30: lerpDouble(a30, other.a30, t)!,
      a40: lerpDouble(a40, other.a40, t)!,
      a50: lerpDouble(a50, other.a50, t)!,
      a60: lerpDouble(a60, other.a60, t)!,
      a70: lerpDouble(a70, other.a70, t)!,
      a80: lerpDouble(a80, other.a80, t)!,
    );
  }
}

extension AppThemeX on BuildContext {
  AppSpacing get spacing => Theme.of(this).extension<AppSpacing>()!;
  AppRadius get radius => Theme.of(this).extension<AppRadius>()!;
  AppSizes get sizes => Theme.of(this).extension<AppSizes>()!;
  AppDurations get durations => Theme.of(this).extension<AppDurations>()!;
  AppAlpha get alpha => Theme.of(this).extension<AppAlpha>()!;
}
