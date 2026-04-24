import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/document/document_detail_screen.dart';
import '../screens/splash/splash_screen.dart';

/// Centralised go_router configuration with token-based redirect guards.
class AppRouter {
  AppRouter._();

  static GoRouter build(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/splash',
      refreshListenable: authProvider,
      redirect: (context, state) {
        final loggedIn = authProvider.isAuthenticated;
        final bootstrapping = authProvider.isBootstrapping;
        final location = state.matchedLocation;

        // Wait until we know whether the saved token is valid.
        if (bootstrapping) {
          return location == '/splash' ? null : '/splash';
        }

        final atAuth = location == '/login' || location == '/register';
        final atSplash = location == '/splash';

        if (!loggedIn) {
          if (atAuth) return null;
          return '/login';
        }

        // Logged in: bounce away from auth/splash to dashboard.
        if (atAuth || atSplash) {
          return '/dashboard';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/splash',
          builder: (_, __) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (_, __) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (_, __) => const RegisterScreen(),
        ),
        GoRoute(
          path: '/dashboard',
          builder: (_, __) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/document/:id',
          builder: (_, state) =>
              DocumentDetailScreen(documentId: state.pathParameters['id']!),
        ),
      ],
      errorBuilder: (_, state) => Scaffold(
        body: Center(child: Text('Sayfa bulunamadı: ${state.uri}')),
      ),
    );
  }
}
