import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'core/api/api_client.dart';
import 'core/theme/app_theme.dart';
import 'core/websocket/websocket_service.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/instruments/providers/market_provider.dart';
import 'features/orders/providers/order_provider.dart';
import 'features/portfolio/providers/portfolio_provider.dart';
import 'features/wallet/providers/wallet_provider.dart';
import 'routes/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final apiClient = ApiClient();
  final wsService = WebSocketService();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: apiClient),
        Provider<WebSocketService>.value(value: wsService),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(
            apiClient: apiClient,
            wsService: wsService,
          ),
        ),
        ChangeNotifierProvider<MarketProvider>(
          create: (_) => MarketProvider(
            apiClient: apiClient,
            wsService: wsService,
          ),
        ),
        ChangeNotifierProvider<OrderProvider>(
          create: (_) => OrderProvider(
            apiClient: apiClient,
            wsService: wsService,
          ),
        ),
        ChangeNotifierProvider<PortfolioProvider>(
          create: (_) => PortfolioProvider(
            apiClient: apiClient,
            wsService: wsService,
          ),
        ),
        ChangeNotifierProvider<WalletProvider>(
          create: (_) => WalletProvider(
            apiClient: apiClient,
            wsService: wsService,
          ),
        ),
      ],
      child: const EXSApp(),
    ),
  );
}

class EXSApp extends StatefulWidget {
  const EXSApp({super.key});

  @override
  State<EXSApp> createState() => _EXSAppState();
}

class _EXSAppState extends State<EXSApp> {
  GoRouter? _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _skipToLogin();
    });
  }

  void _skipToLogin() {
    final authProvider = context.read<AuthProvider>();
    authProvider.forceInitialized();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    _router ??= AppRouter.createRouter(authProvider);

    if (!authProvider.isInitialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        home: const Scaffold(
          backgroundColor: AppTheme.background,
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'EXS',
                  style: TextStyle(
                    color: AppTheme.primary,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 4,
                  ),
                ),
                SizedBox(height: 24),
                CircularProgressIndicator(color: AppTheme.primary),
              ],
            ),
          ),
        ),
      );
    }

    return MaterialApp.router(
      title: 'EXS Trading',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: _router,
    );
  }
}