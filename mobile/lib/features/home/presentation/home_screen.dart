import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../shared/widgets/search_pill.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../notes/domain/notes_view.dart';
import '../../notes/presentation/note_actions.dart';
import '../../notes/presentation/note_navigation.dart';
import '../../notes/presentation/notes_list_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';

/// The start screen: a greeting, search, the AI assistant and the latest notes.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, this.now});

  /// For tests; the greeting depends on the time of day.
  final DateTime Function()? now;

  static const recentCount = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final user = ref.watch(authControllerProvider).value;
    final notes = ref.watch(notesListProvider(NotesView.all));
    final actions = NoteActions(context, ref, NotesView.all);
    final firstName = user?.name.trim().split(' ').first ?? '';

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => ref.read(notesListProvider(NotesView.all).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(
                children: [
                  Text(
                    'QELVORI',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Spacer(),
                  _Avatar(name: user?.name ?? '', onTap: () => context.go('/profile')),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                '${greeting((now ?? DateTime.now)())}${firstName.isEmpty ? '' : ', $firstName'} 👋',
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              Text(
                "Ready to explore today's knowledge?",
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              const SearchPill(),
              const SizedBox(height: 20),
              const AssistantCard(),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(child: Text('Recent notes', style: theme.textTheme.titleMedium)),
                  TextButton(
                    onPressed: () => context.go('/knowledge'),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [Text('See all'), SizedBox(width: 4), Icon(Icons.arrow_forward, size: 16)],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...notes.when(
                skipLoadingOnRefresh: true,
                loading: () => const [
                  Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ],
                error: (error, _) => [
                  Text(ApiException.from(error).message),
                  TextButton(
                    onPressed: () => ref.invalidate(notesListProvider(NotesView.all)),
                    child: const Text('Try again'),
                  ),
                ],
                data: (items) => items.isEmpty
                    ? [_NoNotesYet(onWrite: () => openNote(context, ref))]
                    : [
                        for (final note in items.take(recentCount)) ...[actions.card(note), const SizedBox(height: 10)],
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String greeting(DateTime time) => switch (time.hour) {
  >= 5 && < 12 => 'Good morning',
  >= 12 && < 18 => 'Good afternoon',
  _ => 'Good evening',
};

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Tooltip(
      message: 'Profile',
      child: InkResponse(
        onTap: onTap,
        child: CircleAvatar(
          radius: 18,
          backgroundColor: context.colors.primaryText,
          child: Text(
            initial,
            style: TextStyle(color: colors.onPrimary, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}

/// The way into the assistant, which answers from the user's own notes.
class AssistantCard extends StatelessWidget {
  const AssistantCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: context.colors.aiGradient,
          ),
        ),
        child: InkWell(
          onTap: () => ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Coming next: an assistant that answers from your own notes.'))),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Ask your AI assistant',
                              maxLines: 2,
                              style: theme.textTheme.titleMedium?.copyWith(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '"What do I know about Spring Boot?"',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Answers come from your own notes.',
                        style: theme.textTheme.bodySmall?.copyWith(color: Colors.white.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.2), shape: BoxShape.circle),
                  child: const Icon(Icons.arrow_forward, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoNotesYet extends StatelessWidget {
  const _NoNotesYet({required this.onWrite});

  final VoidCallback onWrite;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.note_alt_outlined, size: 40, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text('No notes yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Your notes, ideas and research will show up here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onWrite,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Write a note'),
            ),
          ],
        ),
      ),
    );
  }
}
