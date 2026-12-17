import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/api_constants.dart';
import 'core/network/dio_client.dart';
import 'core/network/interceptors/logging_interceptor.dart';
import 'core/storage/token_storage.dart';
import 'features/auth/auth_provider.dart';
import 'features/auth/login_screen.dart';
import 'features/main_feature/file_manager_provider.dart';
import 'features/main_feature/screens/main_dashboard_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FileTransferManagerApp());
}

class FileTransferManagerApp extends StatefulWidget {
  final TokenStorage? tokenStorage;
  final DioClient? dioClient;

  const FileTransferManagerApp({
    super.key,
    this.tokenStorage,
    this.dioClient,
  });

  @override
  State<FileTransferManagerApp> createState() => _FileTransferManagerAppState();
}

class _FileTransferManagerAppState extends State<FileTransferManagerApp> {
  late final TokenStorage _tokenStorage;
  late final NetworkLogStore _logStore;
  late final DioClient _dioClient;
  late final AuthProvider _authProvider;
  late final FileManagerProvider _fileManagerProvider;

  @override
  void initState() {
    super.initState();
    _tokenStorage = widget.tokenStorage ?? TokenStorage();
    _logStore = NetworkLogStore();

    late AuthProvider authProviderRef;

    _dioClient = widget.dioClient ??
        DioClient(
          tokenStorage: _tokenStorage,
          logStore: _logStore,
          onTokensRefreshed: (tokens) {
            authProviderRef.handleTokensRefreshed(tokens);
          },
          onSessionExpired: () {
            authProviderRef.handleSessionExpired();
          },
        );

    _authProvider = AuthProvider(
      dioClient: _dioClient,
      tokenStorage: _tokenStorage,
    );
    authProviderRef = _authProvider;

    _fileManagerProvider = FileManagerProvider(dioClient: _dioClient);
    _authProvider.checkInitialSession();
  }

  @override
  void dispose() {
    _fileManagerProvider.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  ThemeData _buildLightTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: ApiConstants.tealSeed,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: ApiConstants.lightSurface,
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 2,
        shadowColor: const Color(0x16004D40),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF6FAFA),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  ThemeData _buildDarkTheme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: ApiConstants.tealSeed,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: CardThemeData(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<FileManagerProvider>.value(
          value: _fileManagerProvider,
        ),
      ],
      child: MaterialApp(
        title: ApiConstants.appTitle,
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.system,
        theme: _buildLightTheme(),
        darkTheme: _buildDarkTheme(),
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

    switch (auth.status) {
      case AuthStatus.initializing:
        return const Scaffold(
          body: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 14),
                Text('Перевірка сесії...'),
              ],
            ),
          ),
        );
      case AuthStatus.authenticated:
        return const MainDashboardScreen();
      case AuthStatus.unauthenticated:
        return const LoginScreen();
    }
  }
}