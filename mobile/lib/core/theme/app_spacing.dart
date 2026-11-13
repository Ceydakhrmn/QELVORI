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

  /// Room at the end of a tab's list so the last card clears the floating bottom bar.
  static const double navClearance = 120;
}

/// Corner radii (§3.2).
abstract final class AppRadius {
  /// Icon tiles and code blocks.
  static const double sm = 12;

  /// Small cards, folder cards, buttons and inputs.
  static const double md = 16;

  /// Large cards and the AI preview.
  static const double lg = 24;
  static const double sheet = 28;

  /// The floating bottom bar.
  static const double nav = 32;
  static const double pill = 999;

  static const card = BorderRadius.all(Radius.circular(md));
  static const largeCard = BorderRadius.all(Radius.circular(lg));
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
  static const double createButton = 52;
  static const double floatingBar = 68;
  static const double noteIconTile = 40;
  static const double folderIcon = 36;
  static const double emptyCircle = 88;
}

/// Shadows, light theme only (§3.3).
abstract final class AppShadows {
  /// Cards and the search bar.
  static const soft = [BoxShadow(color: Color(0x0F18181B), blurRadius: 12, offset: Offset(0, 4))];

  /// The floating bottom bar.
  static const floating = [BoxShadow(color: Color(0x1F18181B), blurRadius: 24, offset: Offset(0, 8))];

  /// The orange new-note button.
  static const raised = [BoxShadow(color: Color(0x59F26430), blurRadius: 14, offset: Offset(0, 6))];
}
