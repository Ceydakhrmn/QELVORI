import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/search_pill.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../notes/domain/note.dart';
import '../../notes/domain/notes_view.dart';
import '../../notes/presentation/note_actions.dart';
import '../../notes/presentation/note_navigation.dart';
import '../../notes/presentation/notes_list_controller.dart';
import 'week_strip.dart';

enum RecentFilter { all, recent, favorites }

/// The start screen: the date and a greeting, search, the week's activity, AI and the latest notes.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.now});

  /// For tests; the greeting and the week depend on the date.
  final DateTime Function()? now;

  static const recentCount = 5;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  RecentFilter _filter = RecentFilter.all;

  List<Note> _filtered(List<Note> notes, DateTime now) => switch (_filter) {
    RecentFilter.all => notes,
    RecentFilter.recent => notes.where((n) => now.difference(n.updatedAt.toLocal()).inDays < 7).toList(),
    RecentFilter.favorites => notes.where((n) => n.favorite).toList(),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final now = (widget.now ?? DateTime.now)();
    final user = ref.watch(authControllerProvider).value;
    final notes = ref.watch(notesListProvider(NotesView.all));
    final actions = NoteActions(context, ref, NotesView.all);
    final firstName = user?.name.trim().split(' ').first ?? '';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.read(notesListProvider(NotesView.all).notifier).refresh(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.navClearance,
            ),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      longDate(now),
                      style: theme.textTheme.labelMedium?.copyWith(color: colors.textSecondary),
                    ),
                  ),
                  _Avatar(name: user?.name ?? '', onTap: () => context.go('/profile')),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                '${greeting(now)}${firstName.isEmpty ? '' : ', $firstName'} 👋',
                style: theme.textTheme.titleMedium?.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text('What are we exploring today?', style: theme.textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.lg),
              const SearchPill(),
              const SizedBox(height: AppSpacing.lg),
              WeekStrip(today: now, notes: notes.value ?? const []),
              const SizedBox(height: AppSpacing.lg),
              _HeroCard(
                hasNotes: notes.value?.isNotEmpty ?? false,
                onTap: () {
                  final latest = notes.value?.firstOrNull;
                  openNote(context, ref, id: latest?.id);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              const AssistantCard(),
              const SizedBox(height: AppSpacing.xl),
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
              const SizedBox(height: AppSpacing.xs),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final (filter, label) in const [
                      (RecentFilter.all, 'All'),
                      (RecentFilter.recent, 'Recently edited'),
                      (RecentFilter.favorites, 'Favorites'),
                    ]) ...[
                      QelvoriPill(
                        label: label,
                        selected: _filter == filter,
                        onTap: () => setState(() => _filter = filter),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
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
                data: (items) {
                  if (items.isEmpty) {
                    return [_NoNotesYet(onWrite: () => openNote(context, ref))];
                  }
                  final shown = _filtered(items, now).take(HomeScreen.recentCount).toList();
                  if (shown.isEmpty) {
                    return [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                        child: Text(
                          _filter == RecentFilter.favorites
                              ? 'No favorites yet. Tap the star on a note.'
                              : 'Nothing edited in the last 7 days.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
                        ),
                      ),
                    ];
                  }
                  return [
                    for (final note in shown) ...[actions.card(note), const SizedBox(height: AppSpacing.sm)],
                  ];
                },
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

const _weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// "Thursday, 13 November"
String longDate(DateTime time) => '${_weekdays[time.weekday - 1]}, ${time.day} ${_months[time.month - 1]}';

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.onTap});

  final String name;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return Tooltip(
      message: 'Profile',
      child: InkResponse(
        onTap: onTap,
        child: CircleAvatar(
          radius: 20,
          backgroundColor: colors.inverseSurface,
          child: Text(
            initial,
            style: TextStyle(color: colors.onInverseSurface, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

/// The orange banner: opens the latest note, where the AI actions are.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.hasNotes, required this.onTap});

  final bool hasNotes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final onHero = colors.onPrimary;
    return Material(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors.aiGradient),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 12, 20),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your knowledge is growing',
                        style: theme.textTheme.titleLarge?.copyWith(color: onHero, fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Summarize your latest notes or expand your ideas with AI.',
                        style: theme.textTheme.bodySmall?.copyWith(color: onHero.withValues(alpha: 0.9)),
                      ),
                      const SizedBox(height: 14),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.inverseSurface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.auto_awesome, size: 16, color: colors.onInverseSurface),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  hasNotes ? 'Open latest note' : 'Write a note',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(color: colors.onInverseSurface),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                ExcludeSemantics(child: _NotesIllustration(color: onHero)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small drawing of stacked notes with a spark, standing in for an illustration.
class _NotesIllustration extends StatelessWidget {
  const _NotesIllustration({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    Widget sheet(double angle, double opacity) => Transform.rotate(
      angle: angle,
      child: Container(
        width: 58,
        height: 72,
        decoration: BoxDecoration(
          color: color.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final w in [30.0, 38.0, 24.0, 34.0]) ...[
              Container(
                width: w,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
    return SizedBox(
      width: 96,
      height: 96,
      child: Stack(
        alignment: Alignment.center,
        children: [
          sheet(-0.22, 0.35),
          sheet(0.12, 0.95),
          Positioned(top: 2, right: 4, child: Icon(Icons.auto_awesome, color: color, size: 26)),
        ],
      ),
    );
  }
}

/// The way into the assistant, which will answer from the user's own notes.
class AssistantCard extends StatelessWidget {
  const AssistantCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final fg = colors.onInverseSurface;
    return Material(
      color: colors.inverseSurface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Coming next: an assistant that answers from your own notes.'))),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: colors.primary, shape: BoxShape.circle),
                child: Icon(Icons.forum_outlined, color: colors.onPrimary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ask your AI assistant', style: theme.textTheme.titleMedium?.copyWith(color: fg)),
                    const SizedBox(height: 2),
                    Text(
                      '"What do I know about Spring Boot?"',
                      style: theme.textTheme.bodySmall?.copyWith(color: fg.withValues(alpha: 0.7)),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: fg.withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text('Soon', style: theme.textTheme.labelSmall?.copyWith(color: fg)),
                ),
              ),
            ],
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
    final colors = context.colors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            Icon(Icons.note_alt_outlined, size: 40, color: colors.primaryText),
            const SizedBox(height: 12),
            Text('No notes yet', style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Your notes, ideas and research will show up here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.textSecondary),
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
