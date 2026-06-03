import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/applications/admin_applications_screen.dart';
import '../features/auth/admin_forget_password_screen.dart';
import '../features/auth/admin_splash_screen.dart';
import '../features/auth/admin_login_screen.dart';
import '../features/auth/admin_signup_screen.dart';
import '../features/dashboard/admin_dashboard_screen.dart';

import '../features/jobs/admin_job_form_screen.dart';
import '../features/jobs/admin_manage_jobs_screen.dart';
import '../features/users/admin_user_portfolio_screen.dart';
import '../services/admin_access_service.dart';
import '../features/users/admin_users_screen.dart';
import '../features/settings/admin_settings_screen.dart';

// ✅ Firestore allowlist-based admin service
final adminAccessServiceProvider = Provider((ref) => AdminAccessService());

final adminRouterProvider = Provider<GoRouter>((ref) {
  final authStream = FirebaseAuth.instance.authStateChanges();

  return GoRouter(
    initialLocation: '/admin/splash',
    refreshListenable: GoRouterRefreshStream(authStream),
    routes: [
      GoRoute(path: '/admin/splash', builder: (_, __) => const AdminSplashScreen()),
      GoRoute(path: '/admin/login', builder: (_, __) => const AdminLoginScreen()),
      GoRoute(path: '/admin/signup', builder: (_, __) => const AdminSignupScreen()),
      GoRoute(path: '/admin/forgot', builder: (_, __) => const AdminForgotPasswordScreen()),
      GoRoute(path: '/admin/dashboard', builder: (_, __) => const AdminDashboardScreen()),


      GoRoute(
        path: '/admin/settings',
        builder: (_, __) => const AdminSettingsScreen(),
      ),
      GoRoute(
        path: '/admin/jobs',
        builder: (_, __) => const AdminManageJobsScreen(), // ✅ list screen
      ),
      GoRoute(
        path: '/admin/jobs/new',
        builder: (_, __) => const AdminJobFormScreen(), // ✅ create
      ),
      GoRoute(
        path: '/admin/jobs/:id/edit',
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          return AdminJobFormScreen(jobId: id); // ✅ edit
        },
      ),
      GoRoute(
        path: '/admin/applications',
        builder: (_, __) => const AdminApplicationsScreen(),
      ),
      GoRoute(
        path: '/admin/users/:uid/portfolio',
        builder: (context, state) {
          final uid = state.pathParameters['uid']!;
          return AdminUserPortfolioScreen(uid: uid);
        },
      ),


  GoRoute(
  path: '/admin/users',
  builder: (_, __) => const AdminUsersScreen(),
  ),


  ],

    redirect: (context, state) {
      final user = FirebaseAuth.instance.currentUser;
      final loc = state.uri.toString();

      final isSplash = loc == '/admin/splash';
      final isAuth = loc == '/admin/login' ||
          loc == '/admin/signup' ||
          loc == '/admin/forgot';

      if (isSplash) return null;

      // Not logged in -> only allow auth pages
      if (user == null) return isAuth ? null : '/admin/login';

      // Logged in -> go dashboard if trying to open auth pages
      if (isAuth) return '/admin/dashboard';

      return null;
    },
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _sub = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _sub;

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }
}
