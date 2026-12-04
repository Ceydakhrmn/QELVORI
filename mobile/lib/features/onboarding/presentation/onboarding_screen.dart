import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../auth/presentation/mascot/fox_mascot.dart';
import '../onboarding_controller.dart';

class _Page {
  const _Page({required this.title, required this.body, required this.pose, required this.icons});

  final String title;
  final String body;
  final FoxPose pose;

  /// Small icons floating around Vori, telling what the page is about.
  final List<IconData> icons;
}

const _pages = [
  _Page(
    title: 'Write it down',
    body: 'Notes, ideas and research, all in one place, in simple Markdown.',
    pose: FoxPose(lookX: -0.6, lookY: 0.6),
    icons: [Icons.edit_note_rounded, Icons.lightbulb_outline_rounded, Icons.bookmark_outline_rounded],
  ),
  _Page(
    title: 'Keep it organized',
    body: 'Folders, tags, favorites and a search that finds every word.',
    pose: FoxPose(lookX: 0.7, lookY: -0.3),
    icons: [Icons.folder_rounded, Icons.sell_outlined, Icons.search_rounded],
  ),
  _Page(
    title: 'Grow it with AI',
    body: 'Summarize, explain and rewrite your notes, and ask questions answered from what you wrote.',
    pose: FoxPose(mood: 1),
    icons: [Icons.auto_awesome, Icons.forum_outlined, Icons.short_text_rounded],
  ),
];

/// The three-step introduction, shown once per device; "Get started" and "Skip" open the app as a guest.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pager = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

  bool _starting = false;

  Future<void> _finish(String route) async {
    await ref.read(onboardingProvider.notifier).complete();
    if (mounted) {
      context.go(route);
    }
  }

  /// Straight into the app as a guest, for 7 free days; signing up comes when the trial ends. If the
  /// trial cannot start (no connection, too many new guests), the sign-in screen says why.
  Future<void> _start() async {
    setState(() => _starting = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(authControllerProvider.notifier).continueAsGuest();
      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ApiException.from(e).message)));
      await _finish('/login');
    } finally {
      if (mounted) {
        setState(() => _starting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.colors;
    final last = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: TextButton(onPressed: _starting ? null : _start, child: const Text('Skip')),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pager,
                itemCount: _pages.length,
                onPageChanged: (page) => setState(() => _page = page),
                itemBuilder: (context, index) {
                  final page = _pages[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _Illustration(pose: page.pose, icons: page.icons),
                        const SizedBox(height: AppSpacing.xxl),
                        Text(page.title, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          page.body,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyLarge?.copyWith(color: colors.textSecondary),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Semantics(
              label: 'Page ${_page + 1} of ${_pages.length}',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? colors.primary : colors.border,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _starting
                      ? null
                      : last
                      ? _start
                      : () => _pager.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
                  child: _starting
                      ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(last ? 'Get started' : 'Next'),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            TextButton(
              onPressed: _starting ? null : () => _finish('/login'),
              child: const Text('I already have an account'),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }
}

/// Vori in a soft peach circle, with the page's icons around it.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.pose, required this.icons});

  final FoxPose pose;
  final List<IconData> icons;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Widget bubble(IconData icon, double size) => Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.surface,
        shape: BoxShape.circle,
        boxShadow: Theme.of(context).brightness == Brightness.light ? AppShadows.soft : null,
      ),
      child: Icon(icon, color: colors.primary, size: size * 0.5),
    );
    return ExcludeSemantics(
      child: SizedBox(
        width: 260,
        height: 240,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 210,
              height: 210,
              decoration: BoxDecoration(color: colors.primaryLight, shape: BoxShape.circle),
            ),
            Positioned(bottom: 18, child: FoxMascot(pose: pose, size: 190)),
            Positioned(top: 8, left: 14, child: bubble(icons[0], 54)),
            Positioned(top: 34, right: 8, child: bubble(icons[1], 46)),
            Positioned(bottom: 30, right: 0, child: bubble(icons[2], 40)),
          ],
        ),
      ),
    );
  }
}
