import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';

import 'core/network/dio_client.dart';
import 'core/storage/cache_service.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/domain/auth_provider.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/posts/data/posts_repository.dart';
import 'features/posts/domain/posts_provider.dart';
import 'features/posts/presentation/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cacheBox = await Hive.openBox<dynamic>(CacheService.boxName);

  final tokenStorage = SecureTokenStorage();
  final cacheService = CacheService(
    store: HiveCacheStore(cacheBox),
    connectivity: Connectivity(),
  );

  late final AuthProvider authProvider;
  late final PostsProvider postsProvider;

  final dioClient = DioClient(
    tokenStorage: tokenStorage,
    onSessionExpired: () {
      postsProvider.reset();
      authProvider.handleSessionExpired();
    },
  );

  final authRepository = AuthRepository(
    dio: dioClient.dio,
    tokenStorage: tokenStorage,
    cacheService: cacheService,
  );
  final postsRepository = PostsRepository(
    dio: dioClient.dio,
    cacheService: cacheService,
  );

  authProvider = AuthProvider(authRepository: authRepository);
  postsProvider = PostsProvider(
    repository: postsRepository,
    cacheService: cacheService,
  );

  await authProvider.checkAutoLogin();

  runApp(
    MiniSocialApp(
      authProvider: authProvider,
      postsProvider: postsProvider,
    ),
  );
}

class MiniSocialApp extends StatelessWidget {
  final AuthProvider authProvider;
  final PostsProvider postsProvider;

  const MiniSocialApp({
    super.key,
    required this.authProvider,
    required this.postsProvider,
  });

  @override
  Widget build(BuildContext context) {
    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFE11D48),
      brightness: Brightness.light,
    );

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider<PostsProvider>.value(value: postsProvider),
      ],
      child: MaterialApp(
        title: 'Соціальна мережа',
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.light,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: lightScheme,
          scaffoldBackgroundColor: const Color(0xFFFFF8F6),
          appBarTheme: const AppBarTheme(
            backgroundColor: Colors.white,
            foregroundColor: Color(0xFF28161A),
            surfaceTintColor: Colors.white,
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFE11D48),
              foregroundColor: Colors.white,
            ),
          ),
        ),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (auth.status == AuthStatus.initial ||
        auth.status == AuthStatus.checking) {
      return const Scaffold(
        backgroundColor: Color(0xFFFFF8F6),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: Color(0xFFE11D48)),
              SizedBox(height: 16),
              Text(
                'Перевірка сесії...',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF7B5D64),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (auth.isAuthenticated) {
      return const HomeScreen();
    }

    return const LoginScreen();
  }
}