
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';

// AUTHENTICATION PAGES
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/signup_page.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';

// MAIN APP PAGES
import '../../features/home/presentation/pages/home_shell.dart';
import '../../features/discovery/presentation/pages/discover_page.dart';
import '../../features/skills/presentation/pages/my_skills_pages.dart';
import '../../features/exchanges/presentation/pages/exchanges_page.dart';
import '../../features/messages/presentation/pages/messages.dart';
import '../../features/profile/presentation/pages/profile_page.dart';

// Listen for Firebase login/logout changes
class AuthRefreshListenable extends ChangeNotifier {
  late final StreamSubscription<User?> _subscription;

  AuthRefreshListenable() {
    _subscription = FirebaseAuth.instance.authStateChanges().listen((_) {
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final _authRefresh = AuthRefreshListenable();

final appRouter = GoRouter(
  initialLocation: '/discover',
  refreshListenable: _authRefresh,

  // AUTHENTICATION PROTECTION
  redirect: (context, state) {
    final isLoggedIn = FirebaseAuth.instance.currentUser != null;

    final authRoutes = [
      '/login',
      '/signup',
      '/forgot-password',
      '/phone-login',
    ];

    final isAuthRoute = authRoutes.contains(state.matchedLocation);

    if (!isLoggedIn && !isAuthRoute) {
      return '/login';
    }

    if (isLoggedIn && isAuthRoute) {
      return '/discover';
    }

    return null;
  },

  routes: [
    // AUTHENTICATION ROUTES
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignupPage(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordPage(),
    ),
    

    // MAIN APP NAVIGATION
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return HomeShell(navigationShell: navigationShell);
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/discover',
              builder: (context, state) => const DiscoverPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/skills',
              builder: (context, state) => const MySkillsPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/exchanges',
              builder: (context, state) => const ExchangesPage(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/messages',
              builder: (context, state) => const Messages(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfilePage(),
            ),
          ],
        ),
      ],
    ),
  ],
);
