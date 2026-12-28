import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/arena/presentation/arena_missing_notes.dart';
import '../../features/arena/presentation/arena_screen.dart';
import '../../features/cv_tailor/presentation/cv_tailor_screen.dart';
import '../../features/inversion/presentation/inversion_screen.dart';
import '../../features/stress_test/presentation/stress_test_screen.dart';
import '../../features/assistant/presentation/assistant_screen.dart';
import '../../features/auth/presentation/auth_controller.dart';
import '../../features/auth/presentation/change_password_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/register_screen.dart';
import '../../features/premium/data/premium_repository.dart';
import '../../features/premium/presentation/premium_screen.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/knowledge/presentation/knowledge_screen.dart';
import '../../features/notes/domain/notes_view.dart';
import '../../features/onboarding/onboarding_controller.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/onboarding/presentation/splash_screen.dart';
import '../../features/notes/presentation/note_editor_screen.dart';
import '../../features/notes/presentation/notes_list_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/search/presentation/search_screen.dart';
import '../../features/statistics/presentation/statistics_screen.dart';
import '../../features/trash/presentation/trash_screen.dart';
import '../../shared/widgets/app_shell.dart';

const _publicRoutes = {'/login', '/register', '/forgot-password', '/onboarding'};

/// The app's top navigator, for sheets that any part of the app can open (such as the upgrade prompt).
final rootNavigatorKey = GlobalKey<NavigatorState>();

final routerProvider = Provider<GoRouter>((ref) {
  // re-run the redirect whenever the user signs in or out, or finishes the introduction
  final authChanges = ValueNotifier<int>(0);
  late final GoRouter router;
  ref.listen(authControllerProvider, (previous, next) {
    authChanges.value++;
    // the redirect only sees the screen underneath one that was pushed, so a guest who signs up or in from
    // inside the app (home banner, profile) is taken home here
    final wasGuest = previous?.value?.isGuest ?? false;
    final account = next.value;
    if (wasGuest && account != null && !account.isGuest) {
      router.go('/home');
    }
  });
  ref.listen(onboardingProvider, (_, _) => authChanges.value++);
  ref.onDispose(authChanges.dispose);

  router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/home',
    refreshListenable: authChanges,
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final onboarding = ref.read(onboardingProvider);
      final location = state.matchedLocation;
      // also when the saved session could not be checked: the splash screen tells why and offers "Try again"
      // (the session stays saved; it is not a sign-out)
      final checking = auth.isLoading && !auth.hasValue;
      final checkFailed = auth.hasError && !auth.hasValue;
      if (checking || checkFailed || (onboarding.isLoading && !onboarding.hasValue)) {
        return location == '/splash' ? null : '/splash';
      }
      final signedIn = auth.value != null;
      if (!signedIn) {
        // the introduction comes first, once per device
        if (!(onboarding.value ?? true)) {
          return location == '/onboarding' ? null : '/onboarding';
        }
        return _publicRoutes.contains(location) && location != '/onboarding' ? null : '/login';
      }
      if (_publicRoutes.contains(location) || location == '/splash') {
        // a guest may go to sign in or sign up from inside the app
        final guestToAccount = auth.value!.isGuest && location != '/splash' && location != '/onboarding';
        return guestToAccount ? null : '/home';
      }
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (context, state) => const SplashScreen()),
      GoRoute(path: '/onboarding', builder: (context, state) => const OnboardingScreen()),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
      GoRoute(
        path: '/forgot-password',
        builder: (context, state) => ForgotPasswordScreen(initialEmail: state.uri.queryParameters['email']),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/home', builder: (context, state) => const HomeScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/knowledge', builder: (context, state) => const KnowledgeScreen())],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/favorites',
                builder: (context, state) => const NotesListScreen(view: NotesView.favorites),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (context, state) => const ProfileScreen())],
          ),
        ],
      ),
      // full-screen pages, opened on top of the tabs
      GoRoute(
        path: '/note/new',
        builder: (context, state) =>
            NoteEditorScreen(startIn: state.extra is NotesView ? state.extra as NotesView : null),
      ),
      GoRoute(
        path: '/note/:id',
        builder: (context, state) => NoteEditorScreen(noteId: state.pathParameters['id']),
      ),
      GoRoute(
        path: '/folder/:id',
        builder: (context, state) =>
            NotesListScreen(view: NotesView.byId(NotesViewKind.folder, state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/tag/:id',
        builder: (context, state) =>
            NotesListScreen(view: NotesView.byId(NotesViewKind.tag, state.pathParameters['id']!)),
      ),
      GoRoute(path: '/change-password', builder: (context, state) => const ChangePasswordScreen()),
      GoRoute(
        path: '/archive',
        builder: (context, state) => const NotesListScreen(view: NotesView.archive),
      ),
      GoRoute(path: '/search', builder: (context, state) => const SearchScreen()),
      GoRoute(path: '/assistant', builder: (context, state) => const AssistantScreen()),
      GoRoute(
        path: '/arena',
        builder: (context, state) {
          final a = state.uri.queryParameters['a'];
          final b = state.uri.queryParameters['b'];
          return hasArenaPair(a, b) ? ArenaScreen(aId: a!, bId: b!) : const ArenaMissingNotesScreen();
        },
      ),
      GoRoute(path: '/cv-tailor', builder: (context, state) => const CvTailorScreen()),
      GoRoute(
        path: '/premium',
        builder: (context, state) =>
            PremiumScreen(source: PremiumSource.fromApiName(state.uri.queryParameters['from'])),
      ),
      GoRoute(
        path: '/invert/:id',
        builder: (context, state) => InversionScreen(noteId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/stress-test/:id',
        builder: (context, state) => StressTestScreen(noteId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/trash', builder: (context, state) => const TrashScreen()),
      GoRoute(path: '/statistics', builder: (context, state) => const StatisticsScreen()),
    ],
  );
  return router;
});
