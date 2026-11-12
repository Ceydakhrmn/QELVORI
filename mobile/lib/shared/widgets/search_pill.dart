import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Looks like a search field; tapping it opens the search screen.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, this.hint = 'Search notes...'});

  final String hint;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: 'Search',
      excludeSemantics: true,
      child: Material(
        color: colors.surfaceContainerLowest,
        shape: StadiumBorder(side: BorderSide(color: colors.outlineVariant)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => context.push('/search'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(
              children: [
                Icon(Icons.search, size: 20, color: colors.onSurfaceVariant),
                const SizedBox(width: 10),
                Text(hint, style: TextStyle(color: colors.onSurfaceVariant)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
