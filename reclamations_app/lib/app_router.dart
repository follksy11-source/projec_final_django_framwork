import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/ticket_list_screen.dart';
import 'screens/ticket_detail_screen.dart';
import 'screens/create_ticket_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/profil_screen.dart';
import 'screens/register_screen.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final isLoggedIn = authState.isLoggedIn;
      final location = state.matchedLocation;
      final isLoginPage = location == '/login';
      final isRegisterPage = location == '/register'; // <- ajoute

      // Pages publiques → pas de redirection
      if (isRegisterPage) return null; // <- ajoute

      if (!isLoggedIn && !isLoginPage) return '/login';
      if (isLoggedIn && isLoginPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
      GoRoute(path: '/tickets', builder: (_, __) => const TicketListScreen()),
      GoRoute(
        path: '/tickets/new',
        builder: (_, __) => const CreateTicketScreen(),
      ),
      GoRoute(
        path: '/tickets/:id',
        builder: (_, state) => TicketDetailScreen(
          ticketId: int.parse(state.pathParameters['id']!),
        ),
      ),
      GoRoute(
          path: '/dashboard', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/profil', builder: (_, __) => const ProfilScreen()),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
    ],
  );
});
