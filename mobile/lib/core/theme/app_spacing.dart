import 'package:flutter/material.dart';

/// Spacing scale (docs/DESIGN_SYSTEM.md §3.1).
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;

  /// Side margin of a screen on a phone.
  static const double screen = lg;

  /// Room at the end of a list so the last card is not hidden behind a button.
  static const double listEnd = 96;
}

/// Corner radii (§3.2).
abstract final class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double sheet = 28;

  static const card = BorderRadius.all(Radius.circular(lg));
}

/// Sizes of controls (§3.4).
abstract final class AppSizes {
  static const double touchTarget = 48;
  static const double primaryButton = 52;
  static const double secondaryButton = 48;
  static const double field = 52;
  static const double filterChip = 36;
  static const double appBar = 56;
  static const double tabAppBar = 64;
  static const double bottomBar = 64;
  static const double createButton = 48;
  static const double noteIconTile = 40;
  static const double folderIcon = 36;
  static const double emptyCircle = 88;
}

/// Shadows, light theme only (§3.3).
abstract final class AppShadows {
  static const soft = [BoxShadow(color: Color(0x0FC2410C), blurRadius: 8, offset: Offset(0, 2))];
  static const raised = [BoxShadow(color: Color(0x4DC2410C), blurRadius: 12, offset: Offset(0, 4))];
}
