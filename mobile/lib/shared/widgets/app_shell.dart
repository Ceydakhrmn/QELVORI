import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notes/presentation/note_navigation.dart';

/// The main tabs with the bottom bar: Home, Knowledge, a button for a new note, Favorites and Profile.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    Widget tab(int index, IconData icon, IconData selectedIcon, String label) {
      final selected = shell.currentIndex == index;
      final color = selected ? colors.primary : colors.onSurfaceVariant;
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
                    Icon(selected ? selectedIcon : icon, color: color),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      style: TextStyle(fontSize: 11, color: color, fontWeight: selected ? FontWeight.w600 : null),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          border: Border(top: BorderSide(color: colors.outlineVariant)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                tab(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
                tab(1, Icons.library_books_outlined, Icons.library_books, 'Knowledge'),
                Expanded(
                  child: Center(
                    child: Tooltip(
                      message: 'New note',
                      child: Material(
                        color: colors.primary,
                        shape: const CircleBorder(),
                        elevation: 3,
                        shadowColor: colors.primary.withValues(alpha: 0.4),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => openNote(context, ref),
                          child: SizedBox.square(dimension: 48, child: Icon(Icons.add, color: colors.onPrimary)),
                        ),
                      ),
                    ),
                  ),
                ),
                tab(2, Icons.star_outline_rounded, Icons.star_rounded, 'Favorites'),
                tab(3, Icons.person_outline, Icons.person, 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
