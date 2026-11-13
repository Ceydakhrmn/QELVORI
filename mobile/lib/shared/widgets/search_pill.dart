import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Looks like a search field; tapping it opens the search screen.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, this.hint = 'Search notes...'});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = Theme.of(context).brightness == Brightness.light;
    return Semantics(
      button: true,
      label: 'Search',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: light ? AppShadows.soft : null,
        ),
        child: Material(
          color: colors.surface,
          shape: StadiumBorder(side: light ? BorderSide.none : BorderSide(color: colors.border)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => context.push('/search'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 22, color: colors.textSecondary),
                  const SizedBox(width: 10),
                  Text(hint, style: TextStyle(color: colors.textSecondary)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
