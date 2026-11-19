import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/notes/presentation/note_navigation.dart';
import 'qelvori_bottom_bar.dart';

/// The main tabs with the domed bottom bar: Home, Knowledge, a raised button for a new note, Favorites and Profile.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const _items = [
    QelvoriNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home_rounded, label: 'Home'),
    QelvoriNavItem(icon: Icons.folder_open_outlined, selectedIcon: Icons.folder_rounded, label: 'Knowledge'),
    QelvoriNavItem(icon: Icons.star_outline_rounded, selectedIcon: Icons.star_rounded, label: 'Favorites'),
    QelvoriNavItem(icon: Icons.person_outline_rounded, selectedIcon: Icons.person_rounded, label: 'Profile'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      // the content scrolls behind the domed bar
      extendBody: true,
      body: shell,
      bottomNavigationBar: QelvoriBottomBar(
        items: _items,
        currentIndex: shell.currentIndex,
        // tapping the open tab again goes back to its start
        onTap: (index) => shell.goBranch(index, initialLocation: index == shell.currentIndex),
        centerIcon: Icons.add_rounded,
        centerTooltip: 'New note',
        onCenterTap: () => openNote(context, ref),
      ),
    );
  }
}
