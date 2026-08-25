import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/screens/login_screen.dart';
import '../features/auth/screens/profile_screen.dart';
import '../features/auth/screens/register_screen.dart';
import '../features/home/screens/main_navigation_shell.dart';
import '../features/home/screens/splash_screen.dart';
import '../features/instruments/screens/instrument_detail_screen.dart';
import '../features/instruments/screens/markets_screen.dart';
import '../features/orders/screens/order_detail_screen.dart';
import '../features/orders/screens/orders_screen.dart';
import '../features/portfolio/screens/portfolio_screen.dart';
import '../features/wallet/screens/wallet_screen.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> _rootNavigatorKey =
      GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter createRouter(AuthProvider authProvider) {
    return GoRouter(
      navigatorKey: _rootNavigatorKey,
      initialLocation: '/login',
      refreshListenable: authProvider,
      redirect: (context, state) {
  final isInitialized = authProvider.isInitialized;
  final isAuthenticated = authProvider.isAuthenticated;
  final location = state.uri.path;

  if (!isInitialized) return null;

  final isAuthRoute =
      location == '/login' || location == '/register';

  if (!isAuthenticated) {
    return isAuthRoute ? null : '/login';
  }

  if (isAuthRoute) {
    return '/markets';
  }

  return null;
},
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) {
            return MainNavigationShell(navigationShell: navigationShell);
          },
          branches: [
            // Branch 0: Markets
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/markets',
                  builder: (context, state) => const MarketsScreen(),
                ),
              ],
            ),

            // Branch 1: Portfolio
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/portfolio',
                  builder: (context, state) => const PortfolioScreen(),
                ),
              ],
            ),

            // Branch 2: Orders
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/orders',
                  builder: (context, state) => const OrdersScreen(),
                ),
              ],
            ),

            // Branch 3: Wallet
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/wallet',
                  builder: (context, state) => const WalletScreen(),
                ),
              ],
            ),

            // Branch 4: Profile
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: '/profile',
                  builder: (context, state) => const ProfileScreen(),
                ),
              ],
            ),
          ],
        ),

        // Sub-screens with root navigator overlay
        GoRoute(
          parentNavigatorKey: _rootNavigatorKey,
          path: '/instruments/:symbol',
          builder: (context, state) {
            final symbol = state.pathParameters['symbol'] ?? 'SNI';
            return InstrumentDetailScreen(symbol: symbol);
          },
        ),
        GoRoute(
          parentNavigatorKey: _rootNavigatorKey,
          path: '/orders/:id',
          builder: (context, state) {
            final id = state.pathParameters['id'] ?? '';
            return OrderDetailScreen(orderId: id);
          },
        ),
      ],
    );
  }
}
