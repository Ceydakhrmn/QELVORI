import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/notes/presentation/note_navigation.dart';

/// The main tabs with a floating bottom bar: Home, Knowledge, a button for a new note, Favorites and Profile.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final light = Theme.of(context).brightness == Brightness.light;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    Widget tab(int index, IconData icon, IconData selectedIcon, String label) {
      final selected = shell.currentIndex == index;
      final color = selected ? colors.primaryText : colors.textSecondary;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          label: label,
          excludeSemantics: true,
          child: InkResponse(
            onTap: () => shell.goBranch(index, initialLocation: index == shell.currentIndex),
            // scales down instead of overflowing with large system font sizes
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // the selected tab's icon grows; the one left behind shrinks back
                    AnimatedScale(
                      scale: selected ? 1.3 : 1,
                      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 250),
                      curve: Curves.easeOutBack,
                      child: Icon(selected ? selectedIcon : icon, color: color),
                    ),
                    const SizedBox(height: 5),
                    Text(label, style: AppTypography.navLabel(color, selected: selected)),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      // the content scrolls behind the floating bar
      extendBody: true,
      body: shell,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(AppSpacing.md, 0, AppSpacing.md, AppSpacing.sm),
        child: Container(
          height: AppSizes.floatingBar,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.nav),
            border: light ? null : Border.all(color: colors.border),
            boxShadow: light ? AppShadows.floating : null,
          ),
          child: Row(
            children: [
              tab(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
              tab(1, Icons.folder_open_outlined, Icons.folder_rounded, 'Knowledge'),
              Expanded(
                child: Center(
                  child: Tooltip(
                    message: 'New note',
                    child: DecoratedBox(
                      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: light ? AppShadows.raised : null),
                      child: Material(
                        color: colors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => openNote(context, ref),
                          child: SizedBox.square(
                            dimension: AppSizes.createButton,
                            child: Icon(Icons.add_rounded, size: 28, color: colors.onPrimary),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              tab(2, Icons.star_outline_rounded, Icons.star_rounded, 'Favorites'),
              tab(3, Icons.person_outline_rounded, Icons.person_rounded, 'Profile'),
            ],
          ),
        ),
      ),
    );
  }
}
